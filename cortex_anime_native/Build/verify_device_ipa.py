#!/usr/bin/env python3
"""Validate a future Apple-built device app AND its embedded WidgetKit executable.
No signing, compilation, quota modification or binary patching is performed here.
"""
import argparse,hashlib,json,plistlib,re,struct,zipfile
from pathlib import Path

def macho(data):
    assert len(data)>=32,'Executable is truncated'
    magic,cpu,sub,typ,ncmds,sizeofcmds,flags,reserved=struct.unpack_from('<8I',data)
    assert magic==0xfeedfacf and cpu==0x100000c and typ==2,'Not an arm64 MH_EXECUTE'
    assert 32+sizeofcmds<=len(data),'Truncated load commands'
    offset=32;platforms=[];signature=False;build_versions=[]
    for _ in range(ncmds):
        assert offset+8<=32+sizeofcmds,'Missing load command'
        cmd,size=struct.unpack_from('<II',data,offset)
        assert size>=8 and offset+size<=32+sizeofcmds,'Invalid load command length'
        if cmd==0x32:
            assert size>=24,'Invalid build-version command'
            platform,minimum,sdk=struct.unpack_from('<III',data,offset+8)
            platforms.append(platform)
            assert minimum >= (26 << 16), 'iOS deployment target regressed below 26 in Mach-O'
            assert sdk >= (26 << 16), 'IPA compiled with an SDK older than iOS 26'
            build_versions.append({'minimum':minimum,'sdk':sdk})
        if cmd==0x1d:signature=True
        offset+=size
    assert offset==32+sizeofcmds,'Incorrect load-command byte count'
    assert 2 in platforms and 7 not in platforms,'Not a physical-device iOS executable'
    return {'architecture':'arm64','macho':'MH_EXECUTE','platforms':platforms,'code_signature_load_command':signature,'build_versions':build_versions}

def verify_archive(z):
    assert z.testzip() is None,'ZIP CRC error'
    names=z.namelist()
    assert len(names)==len(set(names)),'Duplicate ZIP entries'
    assert not any(n.startswith('/') or '..' in n.split('/') for n in names),'Unsafe ZIP path'
    apps=[n for n in names if re.fullmatch(r'Payload/[^/]+\.app/Info\.plist',n)]
    assert len(apps)==1,'Expected one main app'
    app_root=apps[0][:-len('Info.plist')];info=plistlib.loads(z.read(apps[0]))
    assert int(str(info.get('MinimumOSVersion','0')).split('.')[0]) >= 26, 'Main Info.plist minimum iOS is below 26'
    assert int(re.search(r'iphoneos(\d+)',info.get('DTSDKName','iphoneos0')).group(1)) >= 26, 'Main SDK is below iOS 26'
    assert info['CFBundleIdentifier']=='eu.cortex.anime.port','Unexpected main app bundle'
    # 6.2: the Home Screen label must read CortexAnime (it used to truncate to 'CortexAnimeNativ').
    assert info.get('CFBundleDisplayName')=='CortexAnime','Home Screen name is not CortexAnime: %r'%info.get('CFBundleDisplayName')
    assert info.get('CFBundleName')=='CortexAnime','Bundle name is not CortexAnime: %r'%info.get('CFBundleName')
    main=macho(z.read(app_root+info['CFBundleExecutable']))
    plugin_info=app_root+'PlugIns/CortexEpisodesWidget.appex/Info.plist'
    assert plugin_info in names,'Missing compiled embedded WidgetKit extension; old build 2 does not contain this feature'
    extension=plistlib.loads(z.read(plugin_info));extension_root=plugin_info[:-len('Info.plist')]
    assert int(str(extension.get('MinimumOSVersion','0')).split('.')[0]) >= 26, 'Widget minimum iOS is below 26'
    assert extension['CFBundleIdentifier']=='eu.cortex.anime.port.widget','Unexpected widget bundle'
    assert extension.get('NSExtension',{}).get('NSExtensionPointIdentifier')=='com.apple.widgetkit-extension','Wrong extension point'
    assert str(extension['CFBundleVersion'])==str(info['CFBundleVersion']),'Widget/main build mismatch'
    assert extension['CFBundleShortVersionString']==info['CFBundleShortVersionString'],'Widget/main version mismatch'
    widget=macho(z.read(extension_root+extension['CFBundleExecutable']))
    assert any('cortexanime-native-port' in row.get('CFBundleURLSchemes',[]) for row in info.get('CFBundleURLTypes',[])),'Missing isolated native widget URL scheme'
    assert not any(n.endswith('.mobileprovision') for n in names),'Unexpected provisioning profile in unsigned archive'
    assert app_root+'PrivacyInfo.xcprivacy' in names,'Main privacy manifest missing'
    assert extension_root+'PrivacyInfo.xcprivacy' in names,'Widget privacy manifest missing'
    assert not main['code_signature_load_command'] and not widget['code_signature_load_command'],'Unexpected code signature in unsigned archive'
    return {'bundle_id':info['CFBundleIdentifier'],'display_name':info.get('CFBundleDisplayName'),'version':info['CFBundleShortVersionString'],'build':str(info['CFBundleVersion']),**main,'widget':{'bundle_id':extension['CFBundleIdentifier'],'extension_point':'com.apple.widgetkit-extension',**widget},'unsigned':True,'provisioning_profile':False,'installable_without_signing':False,'physical_iphone_tested':False,'widget_signed_or_installed_tested':False}

if __name__=='__main__':
    parser=argparse.ArgumentParser();parser.add_argument('ipa');parser.add_argument('--report');args=parser.parse_args();path=Path(args.ipa)
    with zipfile.ZipFile(path) as z:report=verify_archive(z)
    report.update({'bytes':path.stat().st_size,'sha256':hashlib.sha256(path.read_bytes()).hexdigest()})
    if args.report:Path(args.report).write_text(json.dumps(report,indent=2))
    print(json.dumps(report,indent=2))
