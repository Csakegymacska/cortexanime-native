import SwiftUI
import AVFoundation

// MARK: - 4.2.0 Hangüzenet felvétel és küldés
// Szerver-kontraktus (worker v57, POST /api/messages + /api/groups/{id}/messages):
// image = "data:audio/mp4;base64,..." (vagy audio/m4a), MP4-container kötelező (ftyp),
// teljes string ≤ 380 000 karakter. Az AVAudioRecorder .m4a (AAC) kimenete pontosan ezt adja.
// 24 kHz / 24 kbps mono ≈ 3 KB/s → 90 s ≈ 270 KB → base64 (~360 000 char) a limit ALATT.

final class VoiceNoteRecorder: NSObject, ObservableObject, AVAudioRecorderDelegate {
    @Published var seconds = 0
    @Published var recording = false
    @Published var finished = false
    private var recorder: AVAudioRecorder?
    private var timer: Timer?

    func start() {
        discard()
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try? session.setActive(true)
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("cortex-voice-\(Int(Date().timeIntervalSince1970 * 1000)).m4a")
        let settings: [String: Any] = [
            AVFormatIDKey: kAudioFormatMPEG4AAC,
            AVSampleRateKey: 24000,
            AVNumberOfChannelsKey: 1,
            AVEncoderBitRateKey: 24000,
            AVEncoderAudioQualityKey: AVAudioQuality.medium.rawValue
        ]
        guard let r = try? AVAudioRecorder(url: url, settings: settings) else { return }
        r.delegate = self
        guard r.record(forDuration: 90) else { return }
        recorder = r
        seconds = 0
        recording = true
        finished = false
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            guard let self, let rec = self.recorder, rec.isRecording else { return }
            self.seconds = Int(rec.currentTime)
        }
    }

    /// Leállítás és megtartás — utána a user küldhet vagy dobhat.
    func stopForReview() {
        recorder?.stop() // a delegate állítja: recording=false, finished=true
    }

    func discard() {
        if let url = recorder?.url { try? FileManager.default.removeItem(at: url) }
        recorder?.stop()
        teardown()
    }

    /// data:audio/mp4 payload — nil, ha túl rövid, vagy átlépné a szerver 380 000 karakteres limitjét.
    func payload() -> String? {
        guard let url = recorder?.url else { return nil }
        recorder?.stop()
        let data = (try? Data(contentsOf: url)) ?? Data()
        try? FileManager.default.removeItem(at: url)
        teardown()
        guard data.count > 120 else { return nil }
        let p = "data:audio/mp4;base64," + data.base64EncodedString()
        return p.count <= 372_000 ? p : nil
    }

    func audioRecorderDidFinishRecording(_ r: AVAudioRecorder, successfully flag: Bool) {
        timer?.invalidate(); timer = nil
        if recording {
            recording = false
            finished = flag
        }
    }

    private func teardown() {
        timer?.invalidate(); timer = nil
        recording = false
        finished = false
        seconds = 0
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        recorder = nil
    }
}

// 4.2.0: felvétel-sáv — felvétel közben (vagy a kész hangnál) a composer input-sora helyén áll.
struct VoiceRecordBar: View {
    @ObservedObject private var appearancePaletteRevision = CortexPaletteStore.shared
    @ObservedObject var recorder: VoiceNoteRecorder
    var onSend: (String) -> Void

    private func timeString(_ total: Int) -> String {
        String(format: "%d:%02d", total / 60, total % 60)
    }

    var body: some View {
        HStack(spacing: 10) {
            Button { recorder.discard() } label: {
                Image(systemName: "trash.fill")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.red)
                    .frame(width: 40, height: 40)
                    .background(Color.white.opacity(0.06), in: Circle())
            }
            .accessibilityLabel("Discard recording")
            if recorder.recording {
                Circle().fill(Color.red).frame(width: 9, height: 9)
                    .opacity(recorder.seconds % 2 == 0 ? 1 : 0.3)
                Text(timeString(recorder.seconds))
                    .font(.system(size: 13, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.cortexText)
                Text("Recording… max 1:30").font(.caption2).foregroundStyle(.secondary)
                Spacer()
                Button { recorder.stopForReview() } label: {
                    Image(systemName: "stop.circle.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(Color.cortexPurple)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Stop recording")
            } else {
                Image(systemName: "waveform")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(Color.cortexPurple)
                Text("Voice ready · \(timeString(recorder.seconds))")
                    .font(.subheadline.bold())
                    .foregroundStyle(Color.cortexText)
                Spacer()
                Button {
                    if let payload = recorder.payload() {
                        onSend(payload)
                    } else {
                        recorder.discard() // túl rövid/üres felvétel — eldobás
                    }
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 34))
                        .foregroundStyle(Color.cortexPurple)
                        .frame(width: 44, height: 44)
                }
                .accessibilityLabel("Send voice message")
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 8)
        .background(.ultraThinMaterial)
        .overlay(alignment: .top) { Rectangle().fill(.white.opacity(0.08)).frame(height: 1) }
    }
}
