import AVFoundation
import CallKit
import Foundation
import ReplayKit
import WebRTC

// MARK: - Hívás-2.0 (4.0.0)
//
// Valódi WebRTC hívás a worker /api/calls jelzés-csatornáján (poll, 2 mp).
// Hang mindig; kamera és élő képernyő-megosztás (ReplayKit in-app) opcionális,
// minőség-vezérlővel. Bejövő hívás CallKit-riadóval — akkor is, ha az app
// háttérben van (csend-keep-alive, lásd CallStandby). A régi walkie-talkie
// (CallRoomView) helyét veszi át; a dizájn-fagyasztott fájlok érintetlenek.
//
// Szál-fegyelem: az osztály NEM MainActor — a @Published állapotot csak
// @MainActor-metódusok írják; a WebRTC/CallKit/ReplayKit delegáltjai
// DispatchQueue.main.async-hop-olnak.

struct CallPeer: Identifiable, Equatable {
    let id: Int
    let name: String
    var avatar: String?

    static func == (lhs: CallPeer, rhs: CallPeer) -> Bool {
        lhs.id == rhs.id && lhs.name == rhs.name && lhs.avatar == rhs.avatar
    }
}

/// 6.1.0: élő "nézzük együtt" meghívó a hívásban.
struct WatchInvite: Equatable {
    let room: String
    let animeId: Int
    let title: String
    let episode: Int
    let fromName: String
}

enum CallPhase: Equatable {
    case idle
    case dialing        // kimenő, csöng
    case incoming       // bejövő, csöng
    case connecting     // jelzés tunik (SDP/ICE)
    case active
    case ended(reason: String)
}

enum CallQuality: String, CaseIterable, Identifiable {
    case low, medium, high
    var id: String { rawValue }

    var label: String {
        switch self {
        case .low: return AppLanguage.text(en: "Low", hu: "Alacsony")
        case .medium: return AppLanguage.text(en: "Medium", hu: "Közepes")
        case .high: return AppLanguage.text(en: "High", hu: "Magas")
        }
    }

    var maxBitrateBps: Int {
        switch self {
        case .low: return 320_000
        case .medium: return 1_200_000
        case .high: return 3_000_000
        }
    }

    var shareBitrateBps: Int {
        switch self {
        case .low: return 500_000
        case .medium: return 1_500_000
        case .high: return 2_500_000
        }
    }

    var maxFps: Int { [15, 24, 30][[CallQuality.low, CallQuality.medium, CallQuality.high].firstIndex(of: self) ?? 1] }
    var captureWidth: Int { [640, 1024, 1280][[CallQuality.low, CallQuality.medium, CallQuality.high].firstIndex(of: self) ?? 1] }
    var captureHeight: Int { [480, 640, 720][[CallQuality.low, CallQuality.medium, CallQuality.high].firstIndex(of: self) ?? 1] }
}

/// Bejövő hívás észlelés + CallKit riadó. Csend-keep-alive a háttérben,
/// hogy a poll éljen, amíg az app fel van telepítve és be vagyunk jelentkezve.
final class CallStandby {
    static let shared = CallStandby()
    private var player: AVAudioPlayer?
    private(set) var running = false

    func start() {
        guard !running else { return }
        running = true
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, options: [.mixWithOthers])
            try session.setActive(true)
            let p = try AVAudioPlayer(data: Self.silentWav())
            p.numberOfLoops = -1
            p.volume = 0.015
            p.play()
            player = p
        } catch {
            running = false
        }
    }

    func stop() {
        player?.stop()
        player = nil
        running = false
    }

    /// ~1 mp szinte-hallhatatlan WAV (8 kHz, 8 bit, amplitúdó 3/255 szinusz) —
    /// az iOS így nem függeszti fel a processzt, miközben a poll a bejövő
    /// hívásra figyel. Hangerő gyakorlatilag nulla.
    private static func silentWav() -> Data {
        let rate = 8000
        let samples = rate
        var pcm = Data(capacity: samples)
        for i in 0..<samples {
            let v = 128.0 + 3.0 * sin(2.0 * Double.pi * Double(i) / 80.0)
            pcm.append(UInt8(v.rounded()))
        }
        var d = Data()
        func str(_ s: String) { d.append(s.data(using: .ascii)!) }
        func u32(_ v: UInt32) { var x = v.littleEndian; withUnsafeBytes(of: &x) { d.append(contentsOf: $0) } }
        func u16(_ v: UInt16) { var x = v.littleEndian; withUnsafeBytes(of: &x) { d.append(contentsOf: $0) } }
        str("RIFF"); u32(UInt32(36 + samples)); str("WAVE")
        str("fmt "); u32(16); u16(1); u16(1); u32(UInt32(rate)); u32(UInt32(rate)); u16(1); u16(8)
        str("data"); u32(UInt32(samples))
        d.append(pcm)
        return d
    }
}

/// CallKit-híd: natív hívás-élmény (rendszer-riadó, hangerő, hívó-kép).
/// A delegált-hívások tetszőleges szálon jönnek — MainActor-hop kötelező.
final class CallKitBridge: NSObject, CXProviderDelegate {
    static let shared = CallKitBridge()
    let provider: CXProvider
    private let controller = CXCallController()

    override private init() {
        let cfg = CXProviderConfiguration(localizedName: "CortexAnime")
        cfg.supportsVideo = true
        cfg.maximumCallGroups = 1
        cfg.maximumCallsPerCallGroup = 1
        cfg.includesCallsInRecents = true
        cfg.supportedHandleTypes = [.generic]
        provider = CXProvider(configuration: cfg)
        super.init()
        provider.setDelegate(self, queue: nil)
    }

    func reportIncoming(uuid: UUID, name: String, video: Bool) {
        let update = CXCallUpdate()
        update.remoteHandle = CXHandle(type: .generic, value: name)
        update.hasVideo = video
        update.supportsHolding = false
        update.supportsGrouping = false
        update.supportsUngrouping = false
        update.supportsDTMF = false
        provider.reportNewIncomingCall(with: uuid, update: update) { _ in }
    }

    func reportOutgoingStarted(uuid: UUID, name: String, video: Bool) {
        let action = CXStartCallAction(call: uuid, handle: CXHandle(type: .generic, value: name))
        action.isVideo = video
        let tx = CXTransaction(action: action)
        controller.request(tx) { _ in }
    }

    func reportConnected(uuid: UUID) {
        provider.reportOutgoingCall(with: uuid, connectedAt: Date())
    }

    func reportEnded(uuid: UUID, reason: CXCallEndedReason) {
        provider.reportCall(with: uuid, endedAt: Date(), reason: reason)
    }

    func providerDidReset(_ provider: CXProvider) {
        Task { @MainActor in CallEngine.shared.callKitAudioDeactivated() }
    }

    func provider(_ provider: CXProvider, perform action: CXStartCallAction) {
        action.fulfill()
    }

    func provider(_ provider: CXProvider, perform action: CXAnswerCallAction) {
        Task { @MainActor in CallEngine.shared.callKitAnswered() }
        action.fulfill()
    }

    func provider(_ provider: CXProvider, perform action: CXEndCallAction) {
        Task { @MainActor in CallEngine.shared.callKitEnded() }
        action.fulfill()
    }

    func provider(_ provider: CXProvider, didActivate audioSession: AVAudioSession) {
        Task { @MainActor in CallEngine.shared.callKitAudioActivated(audioSession) }
    }

    func provider(_ provider: CXProvider, didDeactivate audioSession: AVAudioSession) {
        Task { @MainActor in CallEngine.shared.callKitAudioDeactivated() }
    }
}

final class CallEngine: NSObject, ObservableObject {
    static let shared = CallEngine()

    @Published var phase: CallPhase = .idle
    @Published var uiVisible = false
    @Published var muted = false
    @Published var deafened = false
    @Published var speakerOn = true
    @Published var cameraOn = false
    @Published var cameraFront = true
    @Published var sharing = false
    @Published var quality: CallQuality = .medium
    @Published var duration: Int = 0
    @Published var peerMuted = false
    @Published var peerCameraOn = false
    @Published var peerSharing = false
    @Published var remoteVideo: RTCVideoTrack?
    @Published var localVideo: RTCVideoTrack?
    @Published var notice: String?
    @Published var watchInvite: WatchInvite?

    private(set) var callId = 0
    private(set) var peer = CallPeer(id: 0, name: "")
    private(set) var isVideo = false
    private var isCaller = false
    private var uuid: UUID?
    private var sinceId = 0
    private var callKitActive = false

    // 6.0.0: csoport-hívás (multi-party mesh a worker /api/calls/group/* jelzésén)
    @Published var isGroup = false
    @Published private(set) var groupPeers: [CallPeer] = []
    @Published private(set) var tiles: [Int: GroupTile] = [:]
    private var pcs: [Int: RTCPeerConnection] = [:]
    private var pcOwner: [ObjectIdentifier: Int] = [:]
    private var myId = 0

    private var pc: RTCPeerConnection?
    private var audioTrack: RTCAudioTrack?
    private var videoSource: RTCVideoSource?
    private var videoTrack: RTCVideoTrack?
    private var cameraCapturer: RTCCameraVideoCapturer?
    private var remoteAudioTrack: RTCAudioTrack?
    private var durationTimer: Timer?
    private var pollTask: Task<Void, Never>?
    private var monitorTask: Task<Void, Never>?
    private var idleResetTask: Task<Void, Never>?

    private static let factory: RTCPeerConnectionFactory = {
        RTCInitializeSSL()
        return RTCPeerConnectionFactory(
            encoderFactory: RTCDefaultVideoEncoderFactory(),
            decoderFactory: RTCDefaultVideoDecoderFactory())
    }()

    @MainActor private var api: APIClient? { APIClient.shared }

    private var iceServers: [RTCIceServer] {
        [
            RTCIceServer(urlStrings: ["stun:stun.l.google.com:19302", "stun:stun1.l.google.com:19302"]),
            RTCIceServer(urlStrings: ["turn:openrelay.metered.ca:80", "turn:openrelay.metered.ca:443", "turn:openrelay.metered.ca:443?transport=tcp"],
                         username: "openrelayproject", credential: "openrelayproject")
        ]
    }

    private override init() {
        super.init()
    }

    // MARK: - Felügyelet (bejövő észlelés)

    func startMonitoring() {
        guard monitorTask == nil else { return }
        monitorTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                await self.checkIncoming()
                try? await Task.sleep(for: .seconds(3))
            }
        }
    }

    func enterBackground() {
        guard callId == 0 else { return }   // élő hívás alatt a CallKit tartja a processzt
        CallStandby.shared.start()
    }

    func foreground() {
        CallStandby.shared.stop()
        startMonitoring()
    }

    @MainActor private func checkIncoming() async {
        guard phase == .idle, callId == 0, let api, api.signedIn else { return }
        guard let row = try? await api.json("/api/calls/state", query: ["group": "1"]),
              let call = row["call"] as? [String: Any] else { return }
        let status = call["status"] as? String ?? ""
        guard status == "ringing" else { return }
        let id = call["id"] as? Int ?? 0
        guard id > 0 else { return }
        let kind = call["kind"] as? String ?? "audio"
        if (call["isGroup"] as? Bool) == true {
            beginIncomingGroup(id: id, video: kind == "video", members: (call["members"] as? [[String: Any]]) ?? [])
            return
        }
        guard (call["role"] as? String) == "callee" else { return }
        let name = call["peer"] as? String ?? "user"
        let peerId = call["peerId"] as? Int ?? 0
        beginIncoming(id: id, peerId: peerId, name: name, video: kind == "video")
    }

    @MainActor private func beginIncoming(id: Int, peerId: Int, name: String, video: Bool) {
        callId = id
        peer = CallPeer(id: peerId, name: name, avatar: nil)
        isVideo = video
        isCaller = false
        phase = .incoming
        uiVisible = true
        let u = UUID()
        uuid = u
        CallKitBridge.shared.reportIncoming(uuid: u, name: name, video: video)
    }

    @MainActor private func beginIncomingGroup(id: Int, video: Bool, members: [[String: Any]]) {
        callId = id
        peer = CallPeer(id: 0, name: "Csoport hívás", avatar: nil)
        groupPeers = members.compactMap { row in
            guard let mid = row["id"] as? Int, let n = row["name"] as? String else { return nil }
            return CallPeer(id: mid, name: n, avatar: nil)
        }
        isVideo = video
        isCaller = false
        isGroup = true
        myId = APIClient.shared?.user?.id ?? 0
        phase = .incoming
        uiVisible = true
        let u = UUID()
        uuid = u
        CallKitBridge.shared.reportIncoming(uuid: u, name: "Csoport hívás (\(groupPeers.count + 1))", video: video)
    }

    // MARK: - Kimentés / fogadás

    @MainActor func startOutgoing(name: String, video: Bool) {
        guard phase == .idle, callId == 0 else { return }
        guard let api, api.signedIn else {
            phase = .ended(reason: AppLanguage.text(en: "Sign in to call.", hu: "A híváshoz jelentkezz be."))
            uiVisible = true
            scheduleIdleReset()
            return
        }
        guard !name.isEmpty else { return }
        peer = CallPeer(id: 0, name: name, avatar: nil)
        isVideo = video
        isCaller = true
        phase = .dialing
        uiVisible = true
        Task { await self.beginOutgoing() }
    }

    /// 6.0.0: csoport-hívás indítás — több barát egyszerre (mesh, mindenki mindenkivel).
    @MainActor func startGroupOutgoing(names: [String], video: Bool) {
        guard phase == .idle, callId == 0 else { return }
        guard let api, api.signedIn else {
            phase = .ended(reason: AppLanguage.text(en: "Sign in to call.", hu: "A híváshoz jelentkezz be."))
            uiVisible = true
            scheduleIdleReset()
            return
        }
        let list = names.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard !list.isEmpty else { return }
        peer = CallPeer(id: 0, name: "Csoport hívás", avatar: nil)
        isVideo = video
        isCaller = true
        isGroup = true
        myId = api.user?.id ?? 0
        phase = .dialing
        uiVisible = true
        Task { await self.beginGroupOutgoing(list) }
    }

    @MainActor private func beginGroupOutgoing(_ names: [String]) async {
        do {
            guard let api else { return }
            let r = try await api.json("/api/calls/group/start", method: "POST",
                                       body: ["to": names, "kind": isVideo ? "video" : "audio"])
            guard let call = r["call"] as? [String: Any], let id = call["id"] as? Int, id > 0 else {
                throw AppFailure.message(AppLanguage.text(en: "The server refused the call.", hu: "A szerver elutasította a hívást."))
            }
            callId = id
            let u = UUID()
            uuid = u
            CallKitBridge.shared.reportOutgoingStarted(uuid: u, name: "Csoport hívás", video: isVideo)
            try await setupMedia()
            startPolling()
        } catch {
            await endLocal(reason: error.localizedDescription)
        }
    }

    @MainActor private func beginOutgoing() async {
        do {
            guard let api else { return }
            let r = try await api.json("/api/calls/start", method: "POST",
                                       body: ["to": peer.name, "kind": isVideo ? "video" : "audio"])
            guard let call = r["call"] as? [String: Any], let id = call["id"] as? Int, id > 0 else {
                throw AppFailure.message(AppLanguage.text(en: "The server refused the call.", hu: "A szerver elutasította a hívást."))
            }
            callId = id
            let u = UUID()
            uuid = u
            CallKitBridge.shared.reportOutgoingStarted(uuid: u, name: peer.name, video: isVideo)
            try await setupMedia()
            try await makeOffer()
            startPolling()
        } catch {
            await endLocal(reason: error.localizedDescription)
        }
    }

    @MainActor func acceptIncoming() {
        guard phase == .incoming else { return }
        phase = .connecting
        if isGroup { Task { await self.beginGroupAnswer() } } else { Task { await self.beginAnswer() } }
    }

    @MainActor private func beginGroupAnswer() async {
        do {
            guard let api else { return }
            myId = api.user?.id ?? 0
            _ = try await api.json("/api/calls/group/answer", method: "POST", body: ["id": callId])
            try await setupMedia()
            startPolling()
        } catch {
            await endLocal(reason: error.localizedDescription)
        }
    }

    @MainActor private func beginAnswer() async {
        do {
            guard let api else { return }
            _ = try await api.json("/api/calls/answer", method: "POST", body: ["id": callId])
            try await setupMedia()
            startPolling()
        } catch {
            await endLocal(reason: error.localizedDescription)
        }
    }

    @MainActor func declineIncoming() {
        guard phase == .incoming else { return }
        if let u = uuid { CallKitBridge.shared.reportEnded(uuid: u, reason: .declinedElsewhere) }
        let id = callId
        Task {
            _ = try? await APIClient.shared?.json("/api/calls/decline", method: "POST", body: ["id": id])
            self.resetToIdle()
        }
    }

    @MainActor func hangUp() {
        let id = callId
        if let u = uuid { CallKitBridge.shared.reportEnded(uuid: u, reason: .remoteEnded) }
        Task {
            _ = try? await APIClient.shared?.json(isGroup ? "/api/calls/group/leave" : "/api/calls/end", method: "POST", body: ["id": id])
            await self.endLocal(reason: AppLanguage.text(en: "Call ended", hu: "Hívás lezárva"))
        }
    }

    // MARK: - CallKit visszhangok

    @MainActor func callKitAnswered() {
        if phase == .incoming { acceptIncoming() }
    }

    @MainActor func callKitEnded() {
        if phase == .incoming {
            declineIncoming()
        } else if phase == .dialing || phase == .connecting || phase == .active {
            hangUp()
        }
    }

    @MainActor func callKitAudioActivated(_ session: AVAudioSession) {
        callKitActive = true
        RTCAudioSession.sharedInstance().audioSessionDidActivate(session)
        applyRoute()
    }

    @MainActor func callKitAudioDeactivated() {
        callKitActive = false
        RTCAudioSession.sharedInstance().audioSessionDidDeactivate(AVAudioSession.sharedInstance())
    }

    // MARK: - Médiák

    @MainActor private func setupMedia() async throws {
        let config = RTCConfiguration()
        config.iceServers = iceServers
        config.sdpSemantics = .unifiedPlan
        config.continualGatheringPolicy = .gatherContinually
        let constraints = RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil)
        guard let connection = Self.factory.peerConnection(with: config, constraints: constraints, delegate: self) else {
            throw AppFailure.message(AppLanguage.text(en: "WebRTC init failed.", hu: "A WebRTC indítása nem sikerült."))
        }
        pc = connection

        let aSource = Self.factory.audioSource(with: RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil))
        let aTrack = Self.factory.audioTrack(with: aSource, trackId: "cx-a")
        connection.add(aTrack, streamIds: ["cx0"])
        audioTrack = aTrack

        let vSource = Self.factory.videoSource()
        let vTrack = Self.factory.videoTrack(with: vSource, trackId: "cx-v")
        vTrack.isEnabled = false
        connection.add(vTrack, streamIds: ["cx0"])
        videoSource = vSource
        videoTrack = vTrack
        localVideo = vTrack
        cameraCapturer = RTCCameraVideoCapturer(delegate: vSource)
        if isVideo {
            cameraOn = true
            startCamera(position: cameraFront ? .front : .back)
        }
        applyQuality()
    }

    @MainActor private func startCamera(position: AVCaptureDevice.Position) {
        guard let capturer = cameraCapturer else { return }
        let session = AVCaptureDevice.DiscoverySession(deviceTypes: [.builtInWideAngleCamera],
                                                       mediaType: .video, position: position)
        let device = session.devices.first
            ?? AVCaptureDevice.DiscoverySession(deviceTypes: [.builtInWideAngleCamera],
                                                mediaType: .video, position: .unspecified).devices.first
        guard let device else { cameraOn = false; return }
        guard let format = Self.bestFormat(for: device) else { return }
        capturer.startCapture(with: device, format: format, fps: quality.maxFps)
        videoTrack?.isEnabled = true
    }

    private static func bestFormat(for device: AVCaptureDevice) -> AVCaptureDevice.Format? {
        let formats = RTCCameraVideoCapturer.supportedFormats(for: device)
        guard !formats.isEmpty else { return nil }
        let target = CGSize(width: 1280, height: 720)
        var best = formats[0]
        var bestDiff = Int.max
        for fmt in formats {
            let dim = CMVideoFormatDescriptionGetDimensions(fmt.formatDescription)
            let diff = abs(Int(dim.width) - Int(target.width)) + abs(Int(dim.height) - Int(target.height))
            if diff < bestDiff { best = fmt; bestDiff = diff }
        }
        return best
    }

    // MARK: - SDP / ICE

    private func makeOffer() async throws {
        guard let pc else { return }
        let constraints = RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil)
        let desc: RTCSessionDescription = try await withCheckedThrowingContinuation { cont in
            pc.offer(for: constraints) { sdp, error in
                if let sdp { cont.resume(returning: sdp) }
                else { cont.resume(throwing: error ?? AppFailure.message("offer failed")) }
            }
        }
        try await apply(desc, remote: false)
        sendSignal("offer", ["type": "offer", "sdp": desc.sdp])
    }

    private func makeAnswer() async throws {
        guard let pc else { return }
        let constraints = RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil)
        let desc: RTCSessionDescription = try await withCheckedThrowingContinuation { cont in
            pc.answer(for: constraints) { sdp, error in
                if let sdp { cont.resume(returning: sdp) }
                else { cont.resume(throwing: error ?? AppFailure.message("answer failed")) }
            }
        }
        try await apply(desc, remote: false)
        sendSignal("answer", ["type": "answer", "sdp": desc.sdp])
    }

    private func apply(_ desc: RTCSessionDescription, remote: Bool) async throws {
        guard let pc else { return }
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            let done = { (error: Error?) in
                if let error { cont.resume(throwing: error) } else { cont.resume() }
            }
            if remote { pc.setRemoteDescription(desc, completionHandler: done) }
            else { pc.setLocalDescription(desc, completionHandler: done) }
        }
    }

    // MARK: - 6.0.0 Csoport-mesh

    @MainActor private func syncGroupMembers(_ rows: [[String: Any]]) async {
        var incoming: [CallPeer] = []
        for row in rows {
            guard let mid = row["id"] as? Int, let n = row["name"] as? String, mid != myId else { continue }
            incoming.append(CallPeer(id: mid, name: n, avatar: nil))
        }
        groupPeers = incoming
        for gone in pcs.keys where !incoming.contains(where: { $0.id == gone }) {
            pcs[gone]?.close()
            pcs.removeValue(forKey: gone)
            tiles.removeValue(forKey: gone)
        }
        pcOwner = pcOwner.filter { _, owner in incoming.contains(where: { $0.id == owner }) }
        for member in incoming {
            ensureGroupPeer(member)
            // Determinista kezdeményező: a kisebb user-id készítí az ajánlatot.
            if myId != 0, myId < member.id, tiles[member.id]?.negotiated != true {
                tiles[member.id]?.negotiated = true
                try? await makeOffer(member)
            }
        }
    }

    @MainActor private func ensureGroupPeer(_ member: CallPeer) {
        guard pcs[member.id] == nil else { return }
        let config = RTCConfiguration()
        config.iceServers = iceServers
        config.sdpSemantics = .unifiedPlan
        config.continualGatheringPolicy = .gatherContinually
        let constraints = RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil)
        guard let connection = Self.factory.peerConnection(with: config, constraints: constraints, delegate: self) else { return }
        pcs[member.id] = connection
        pcOwner[ObjectIdentifier(connection)] = member.id
        if let aTrack = audioTrack { connection.add(aTrack, streamIds: ["cx0"]) }
        if let vTrack = videoTrack { connection.add(vTrack, streamIds: ["cx0"]) }
        tiles[member.id] = GroupTile(id: member.id, name: member.name)
    }

    private func makeOffer(_ member: CallPeer) async throws {
        guard let connection = pcs[member.id] else { return }
        let constraints = RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil)
        let desc: RTCSessionDescription = try await withCheckedThrowingContinuation { cont in
            connection.offer(for: constraints) { sdp, error in
                if let sdp { cont.resume(returning: sdp) }
                else { cont.resume(throwing: error ?? AppFailure.message("offer failed")) }
            }
        }
        try await apply(desc, remote: false, on: connection)
        sendSignal("offer", ["type": "offer", "sdp": desc.sdp, "to": member.id])
    }

    private func makeAnswer(_ connection: RTCPeerConnection, memberId: Int) async throws {
        let constraints = RTCMediaConstraints(mandatoryConstraints: nil, optionalConstraints: nil)
        let desc: RTCSessionDescription = try await withCheckedThrowingContinuation { cont in
            connection.answer(for: constraints) { sdp, error in
                if let sdp { cont.resume(returning: sdp) }
                else { cont.resume(throwing: error ?? AppFailure.message("answer failed")) }
            }
        }
        try await apply(desc, remote: false, on: connection)
        sendSignal("answer", ["type": "answer", "sdp": desc.sdp, "to": memberId])
    }

    private func apply(_ desc: RTCSessionDescription, remote: Bool, on connection: RTCPeerConnection) async throws {
        try await withCheckedThrowingContinuation { (cont: CheckedContinuation<Void, Error>) in
            let done = { (error: Error?) in
                if let error { cont.resume(throwing: error) } else { cont.resume() }
            }
            if remote { connection.setRemoteDescription(desc, completionHandler: done) }
            else { connection.setLocalDescription(desc, completionHandler: done) }
        }
    }

    @MainActor private func handleGroupSignal(kind: String, payload: String, from: Int) async {
        guard let data = payload.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }
        let to = obj["to"] as? Int ?? 0
        guard to == 0 || to == myId else { return }
        switch kind {
        case "offer":
            guard let sdp = obj["sdp"] as? String else { return }
            ensureGroupPeer(groupPeers.first(where: { $0.id == from }) ?? CallPeer(id: from, name: "user", avatar: nil))
            guard let connection = pcs[from] else { return }
            do {
                try await apply(RTCSessionDescription(type: .offer, sdp: sdp), remote: true, on: connection)
                try await makeAnswer(connection, memberId: from)
                markConnected()
            } catch {
                await endLocal(reason: error.localizedDescription)
            }
        case "answer":
            guard let sdp = obj["sdp"] as? String, let connection = pcs[from] else { return }
            do {
                try await apply(RTCSessionDescription(type: .answer, sdp: sdp), remote: true, on: connection)
                markConnected()
            } catch {
                await endLocal(reason: error.localizedDescription)
            }
        case "ice":
            guard let cand = obj["candidate"] as? String else { return }
            let mid = obj["sdpMid"] as? String ?? "0"
            let index = obj["sdpMLineIndex"] as? Int ?? 0
            pcs[from]?.add(RTCIceCandidate(sdp: cand, sdpMLineIndex: Int32(index), sdpMid: mid)) { _ in }
        case "mute":
            tiles[from]?.muted = (payload as NSString).range(of: "\"muted\":true").location != NSNotFound
        case "camera":
            tiles[from]?.cameraOn = (payload as NSString).range(of: "\"on\":true").location != NSNotFound
        case "share":
            tiles[from]?.sharing = (payload as NSString).range(of: "\"on\":true").location != NSNotFound
        case "watch":
            handleWatchPayload(payload)
        default:
            break
        }
    }

    // MARK: - Jelzés

    private func sendSignal(_ kind: String, _ payload: [String: Any]) {
        guard callId > 0, let data = try? JSONSerialization.data(withJSONObject: payload),
              let text = String(data: data, encoding: .utf8) else { return }
        let id = callId
        Task { @MainActor in
            _ = try? await APIClient.shared?.json("/api/calls/signal", method: "POST",
                                                  body: ["id": id, "kind": kind, "payload": text])
        }
    }

    private func startPolling() {
        pollTask?.cancel()
        pollTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                await self.beat()
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    @MainActor private func beat() async {
        guard let api, callId > 0 else { return }
        let id = callId
        // heartbeat — a sweep ne vágja le; és a státuszt is visszaadja
        var alive = false
        if let hb = try? await api.json("/api/calls/heartbeat", method: "POST", body: ["id": id]) {
            alive = true
            if let status = hb["status"] as? String, !(status == "ringing" || status == "active") {
                await endLocal(reason: AppLanguage.text(en: "Call ended", hu: "Hívás lezárva"))
                return
            }
        }
        guard let r = try? await api.json("/api/calls/poll", query: ["id": String(id), "since": String(sinceId), "group": isGroup ? "1" : "0"]) else {
            // 404 (a hívást a sweep lezárta) vagy hálózati hiba: csak ha a hívás él, zárjunk le
            if !alive {
                await endLocal(reason: AppLanguage.text(en: "Connection lost", hu: "A kapcsolat megszakadt"))
            }
            return
        }
        if let call = r["call"] as? [String: Any], let status = call["status"] as? String,
           !(status == "ringing" || status == "active") {
            await endLocal(reason: AppLanguage.text(en: "Call ended", hu: "Hívás lezárva"))
            return
        }
        if let call = r["call"] as? [String: Any], (call["isGroup"] as? Bool) == true {
            await syncGroupMembers((call["members"] as? [[String: Any]]) ?? [])
        }
        guard let signals = r["signals"] as? [[String: Any]] else { return }
        for s in signals {
            let sid = s["id"] as? Int ?? 0
            if sid > sinceId { sinceId = sid }
            await handleSignal(kind: s["kind"] as? String ?? "", payload: s["payload"] as? String ?? "", from: s["from"] as? Int ?? 0)
        }
    }

    @MainActor private func handleSignal(kind: String, payload: String, from: Int = 0) async {
        if isGroup { await handleGroupSignal(kind: kind, payload: payload, from: from); return }
        switch kind {
        case "offer":
            guard let data = payload.data(using: .utf8),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let sdp = obj["sdp"] as? String else { return }
            let desc = RTCSessionDescription(type: .offer, sdp: sdp)
            do {
                try await apply(desc, remote: true)
                try await makeAnswer()
                markConnected()
            } catch {
                await endLocal(reason: error.localizedDescription)
            }
        case "answer":
            guard let data = payload.data(using: .utf8),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let sdp = obj["sdp"] as? String else { return }
            let desc = RTCSessionDescription(type: .answer, sdp: sdp)
            do {
                try await apply(desc, remote: true)
                markConnected()
            } catch {
                await endLocal(reason: error.localizedDescription)
            }
        case "ice":
            guard let data = payload.data(using: .utf8),
                  let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let cand = obj["candidate"] as? String else { return }
            let mid = obj["sdpMid"] as? String ?? "0"
            let index = obj["sdpMLineIndex"] as? Int ?? 0
            pc?.add(RTCIceCandidate(sdp: cand, sdpMLineIndex: Int32(index), sdpMid: mid)) { _ in }
        case "mute":
            peerMuted = (payload as NSString).range(of: "\"muted\":true").location != NSNotFound
        case "camera":
            peerCameraOn = (payload as NSString).range(of: "\"on\":true").location != NSNotFound
        case "share":
            peerSharing = (payload as NSString).range(of: "\"on\":true").location != NSNotFound
        case "watch":
            handleWatchPayload(payload)
        default:
            break
        }
    }

    @MainActor private func handleWatchPayload(_ payload: String) {
        guard let data = payload.data(using: .utf8),
              let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let room = obj["room"] as? String,
              let animeId = obj["animeId"] as? Int,
              let title = obj["title"] as? String,
              let episode = obj["episode"] as? Int else { return }
        watchInvite = WatchInvite(room: room, animeId: animeId, title: title,
                                  episode: episode, fromName: obj["name"] as? String ?? "Friend")
    }

    @MainActor private func markConnected() {
        guard phase != .active else { return }
        phase = .active
        if isCaller, let u = uuid { CallKitBridge.shared.reportConnected(uuid: u) }
        durationTimer?.invalidate()
        durationTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            DispatchQueue.main.async { self?.duration += 1 }
        }
    }

    /// 6.1.0: watch-together meghívó kiküldése a hívás minden résztvevőjének.
    @MainActor func sendWatchInvite(room: String, animeId: Int, title: String, episode: Int) {
        let name = APIClient.shared?.user?.username ?? "Host"
        sendSignal("watch", ["room": room, "animeId": animeId, "title": title,
                             "episode": episode, "name": name, "to": 0])
    }

    // MARK: - Lezárás

    @MainActor private func endLocal(reason: String) async {
        pollTask?.cancel(); pollTask = nil
        durationTimer?.invalidate(); durationTimer = nil
        await cameraCapturer?.stopCapture()
        if sharing { RPScreenRecorder.shared().stopCapture { _ in } }
        pc?.close()
        pc = nil
        for (_, connection) in pcs { connection.close() }
        pcs.removeAll(); pcOwner.removeAll()
        groupPeers = []; tiles = [:]; isGroup = false; myId = 0
        remoteAudioTrack = nil
        remoteVideo = nil
        localVideo = nil
        audioTrack = nil
        videoTrack = nil
        videoSource = nil
        cameraCapturer = nil
        phase = .ended(reason: reason)
        scheduleIdleReset()
    }

    @MainActor private func scheduleIdleReset() {
        idleResetTask?.cancel()
        idleResetTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled else { return }
            self?.resetToIdle()
        }
    }

    @MainActor private func resetToIdle() {
        peerMuted = false; peerCameraOn = false; peerSharing = false
        muted = false; deafened = false; sharing = false; cameraOn = false
        duration = 0; sinceId = 0; callId = 0; uuid = nil; isVideo = false; isCaller = false
        watchInvite = nil
        peer = CallPeer(id: 0, name: "")
        phase = .idle
        uiVisible = false
    }

    // MARK: - Vezérlők

    @MainActor func toggleMute() {
        muted.toggle()
        audioTrack?.isEnabled = !muted
        sendSignal("mute", ["muted": muted])
    }

    @MainActor func toggleDeafen() {
        deafened.toggle()
        if isGroup { for key in tiles.keys { tiles[key]?.audio?.isEnabled = !deafened } }

        remoteAudioTrack?.isEnabled = !deafened
    }

    @MainActor func toggleSpeaker() {
        speakerOn.toggle()
        applyRoute()
    }

    private func applyRoute() {
        guard !callKitActive else { return }   // CallKit-aktivált sessionnél az override a CallKit dolga
        try? AVAudioSession.sharedInstance().overrideOutputAudioPort(speakerOn ? .speaker : .none)
    }

    @MainActor func toggleCamera() {
        guard !sharing else { return }
        cameraOn.toggle()
        if cameraOn {
            startCamera(position: cameraFront ? .front : .back)
        } else {
            if let cc = cameraCapturer { Task { await cc.stopCapture() } }
            videoTrack?.isEnabled = false
        }
        sendSignal("camera", ["on": cameraOn])
    }

    @MainActor func flipCamera() {
        cameraFront.toggle()
        if cameraOn { startCamera(position: cameraFront ? .front : .back) }
    }

    @MainActor func toggleShare() {
        if sharing { stopShare() } else { startShare() }
    }

    @MainActor private func startShare() {
        let recorder = RPScreenRecorder.shared()
        guard recorder.isAvailable else {
            notice = AppLanguage.text(en: "Screen capture is not available.", hu: "A képernyő-rögzítés nem érhető el.")
            return
        }
        if cameraOn {
            cameraOn = false
            if let cc = cameraCapturer { Task { await cc.stopCapture() } }
            sendSignal("camera", ["on": false])
        }
        recorder.startCapture(handler: { [weak self] sample, type, _ in
            guard let self, type == .video, let pixel = CMSampleBufferGetImageBuffer(sample) else { return }
            let seconds = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sample))
            let frame = RTCVideoFrame(buffer: RTCCVPixelBuffer(pixelBuffer: pixel),
                                      rotation: ._0,
                                      timeStampNs: Int64(seconds * 1_000_000_000))
            self.pushScreenFrame(frame)
        }, completionHandler: { _ in })
        sharing = true
        videoTrack?.isEnabled = true
        sendSignal("share", ["on": true, "quality": quality.rawValue])
        applyQuality()
    }

    /// A ReplayKit-szál hívja — a frame-push szálbiztos, a hivatkozott
    /// referenciák egyszer kiolvashatók (nem MainActor-érintés).
    private let framePushLock = NSLock()
    private func pushScreenFrame(_ frame: RTCVideoFrame) {
        framePushLock.lock()
        let capturer = cameraCapturer
        let source = videoSource
        framePushLock.unlock()
        guard let capturer, let source else { return }
        source.capturer(capturer, didCapture: frame)
    }

    @MainActor private func stopShare() {
        RPScreenRecorder.shared().stopCapture { _ in }
        sharing = false
        if !cameraOn { videoTrack?.isEnabled = false }
        sendSignal("share", ["on": false])
    }

    @MainActor func setQuality(_ q: CallQuality) {
        quality = q
        applyQuality()
        sendSignal("quality", ["level": q.rawValue])
    }

    @MainActor private func applyQuality() {
        guard let pc else { return }
        let bps = sharing ? quality.shareBitrateBps : quality.maxBitrateBps
        for sender in pc.senders where sender.track?.kind == "video" {
            let params = sender.parameters
            if params.encodings.isEmpty {
                let enc = RTCRtpEncodingParameters()
                enc.maxBitrateBps = NSNumber(value: bps)
                enc.maxFramerate = NSNumber(value: quality.maxFps)
                params.encodings = [enc]
            } else if let enc = params.encodings.first {
                enc.maxBitrateBps = NSNumber(value: bps)
                enc.maxFramerate = NSNumber(value: quality.maxFps)
            }
            sender.parameters = params
        }
        videoSource?.adaptOutputFormat(toWidth: Int32(quality.captureWidth),
                                       height: Int32(quality.captureHeight),
                                       fps: Int32(quality.maxFps))
    }
}

// MARK: - RTCPeerConnectionDelegate (WebRTC-szálakból jön, mindig main-hop)

extension CallEngine: RTCPeerConnectionDelegate {
    func peerConnection(_ peerConnection: RTCPeerConnection, didChange stateChanged: RTCSignalingState) {}

    func peerConnection(_ peerConnection: RTCPeerConnection, didAdd rtpReceiver: RTCRtpReceiver, streams mediaStreams: [RTCMediaStream]) {
        let track = rtpReceiver.track
        DispatchQueue.main.async {
            let owner = self.pcOwner[ObjectIdentifier(peerConnection)]
            if track?.kind == "video" {
                let video = track as? RTCVideoTrack
                video?.isEnabled = true
                if self.isGroup, let owner {
                    self.tiles[owner]?.video = video
                } else {
                    self.remoteVideo = video
                }
            } else if track?.kind == "audio" {
                let audio = track as? RTCAudioTrack
                audio?.isEnabled = !self.deafened
                if self.isGroup, let owner {
                    self.tiles[owner]?.audio = audio
                } else {
                    self.remoteAudioTrack = audio
                }
            }
        }
    }

    func peerConnection(_ peerConnection: RTCPeerConnection, didRemove rtpReceiver: RTCRtpReceiver, streams mediaStreams: [RTCMediaStream]) {}

    func peerConnection(_ peerConnection: RTCPeerConnection, didAdd stream: RTCMediaStream) {}

    func peerConnection(_ peerConnection: RTCPeerConnection, didRemove stream: RTCMediaStream) {}

    func peerConnection(_ peerConnection: RTCPeerConnection, didRemove candidates: [RTCIceCandidate]) {}

    func peerConnectionShouldNegotiate(_ peerConnection: RTCPeerConnection) {}

    func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCIceConnectionState) {
        guard newState == .failed else { return }
        DispatchQueue.main.async {
            MainActor.assumeIsolated {
                if self.phase == .active { self.hangUp() }
            }
        }
    }

    func peerConnection(_ peerConnection: RTCPeerConnection, didChange newState: RTCIceGatheringState) {}

    func peerConnection(_ peerConnection: RTCPeerConnection, didGenerate candidate: RTCIceCandidate) {
        let owner = pcOwner[ObjectIdentifier(peerConnection)]
        if isGroup, let owner {
            sendSignal("ice", ["sdpMid": candidate.sdpMid ?? "0",
                               "sdpMLineIndex": Int(candidate.sdpMLineIndex),
                               "candidate": candidate.sdp, "to": owner])
        } else {
            sendSignal("ice", ["sdpMid": candidate.sdpMid ?? "0",
                               "sdpMLineIndex": Int(candidate.sdpMLineIndex),
                               "candidate": candidate.sdp])
        }
    }

    func peerConnection(_ peerConnection: RTCPeerConnection, didOpen dataChannel: RTCDataChannel) {}
}

/// 6.0.0: egy csoport-tag média-csempéje a hívó képernyőn.
struct GroupTile: Identifiable {
    let id: Int
    var name: String
    var video: RTCVideoTrack?
    var audio: RTCAudioTrack?
    var muted = true
    var cameraOn = false
    var sharing = false
    var negotiated = false
}
