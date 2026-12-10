"""Local static/executable checks; never claim an Android or network test."""
from pathlib import Path
import subprocess,sys,tempfile,hashlib,shutil
from build_desktop import build,mobile_styles
from patch_menus import patch
here=Path(__file__).resolve().parent
up=Path(sys.argv[1]).resolve(); pkg=up/'extensions/extension/src/main/java/app/spicetify/extension/spotify/extensions'
s=(here.parent/'desktop-093/extension.js').read_text();g=build();a=s.index('(function mwBoot070(){');b=s.index('\n})();',s.index('function init(){if(!window.Spicetify?.Player?.addEventListener)',a))+len('\n})();')
assert s[a:b] in g, 'Desktop ranking or queue logic changed'
a=s.index('// MyWave AI 0.8.0:');b=s.index('(function mwBoot070(){');assert s[a:b] in g
for name in ['MyWaveGate070','MyWaveApp','MyWaveDay070','MyWaveDirections','MyWaveStats070','__mwNativePreferences','mwMobileDraft078']:
    assert name in g,name
assert '0.7.17 / 0.9.3 AI Beta' in (here/'MyWaveNativeSettings.java').read_text()
assert 'mwSpotifyPreferences726' not in g
assert 'mwMiniDraft090' not in g and 'mw-full-footer070' not in g and 'mw-mini-now090' not in g
assert 'mw-mini-fallback091' not in mobile_styles()
assert 'ui.intensity' not in g and 'ui.blur' not in g
assert 'mwVisualEnvelope078' in g and 'mw-mobile-feedback078' in g
assert 'slider("intensity"' not in (here/'MyWaveNativeSettings.java').read_text()
assert 'slider("blur"' not in (here/'MyWaveNativeSettings.java').read_text()
assert 'mywave-settings-shell' not in (here/'apply.py').read_text()
assert 'Lp/sbz;->c:Lp/sbz;' in (here/'standalone.py').read_text()
assert "className:'mw-bass-option'" not in g
assert "topButton724('full'" not in g and "mw-mobile-gear" not in g
assert "className:'mw-mobile-hero-main'" in g
assert "requestFullscreen" not in g
assert "className:'mw-head'" not in g and 'MY WAVE  /  ANDROID' not in g
assert 'bassLease' not in g and 'liveBass' not in g and 'bassLocal' not in g
assert 'AudioDriver' not in (here/'MyWavePatch.kt').read_text()
assert 'MyWaveBass' not in (here/'MyWavePort.java').read_text()
assert 'minmax(0,1fr)' in g
assert 'SpotifyStyle.style(control)' in (here/'MyWaveNativeSettings.java').read_text()
assert '__mwHeroGestureProps' in g and '__mwAttachShade' in g
assert "RootlistAPI:{getContents:" in (here/"android-adapter.js").read_text()
with tempfile.TemporaryDirectory() as td:
    td=Path(td); (td/'desktop.js').write_text(g)
    subprocess.run(['node','--check',str(td/'desktop.js')],check=True)
    subprocess.run(['node','--check',str(here/'android-adapter.js')],check=True)
    menu=td/'ExtensionMenus.java';shutil.copy(pkg/'ExtensionMenus.java',menu);patch(menu);assert menu.read_text().count('MyWavePort.openSeed(')==2
    for n in ['Wire.java']:
        shutil.copy(pkg/n,td/n)
    for name in ['MyWaveAccount.java','MyWaveAccountTest.java']: shutil.copy(here/name,td/name)
    shutil.copy(here/'MyWaveQueue.java',td/'MyWaveQueue.java')
    shutil.copy(here/'MyWaveQueueTest.java',td/'MyWaveQueueTest.java')
    for name in ['MyWaveCollection.java','MyWaveCollectionTest.java']: shutil.copy(here/name,td/name)
    subprocess.run(['javac','-d',str(td),*[str(f) for f in td.glob('*.java') if f.name!='ExtensionMenus.java']],check=True)
    subprocess.run(['java','-cp',str(td),'app.spicetify.extension.spotify.extensions.MyWaveQueueTest'],check=True)
    subprocess.run(['java','-cp',str(td),'app.spicetify.extension.spotify.extensions.MyWaveAccountTest'],check=True)
    subprocess.run(['java','-cp',str(td),'app.spicetify.extension.spotify.extensions.MyWaveCollectionTest'],check=True)
    subprocess.run(['node',str(here/'test_mobile_gestures.mjs')],check=True)
    subprocess.run(['node',str(here/'test_swipe_transport.mjs')],check=True)
    subprocess.run(['node',str(here/'test_native_preferences.mjs')],check=True)
    subprocess.run(['node',str(here/'test_account_adapter.mjs')],check=True)
    subprocess.run(['node',str(here/'test_mobile_adapter.mjs')],check=True)
    subprocess.run(['node',str(here/'test_track_like.mjs')],check=True)
    subprocess.run(['node',str(here/'test_play_transport.mjs')],check=True)
    subprocess.run(['node',str(here/'test_visual_runtime.mjs')],check=True)
    subprocess.run(['node',str(here/'test_artwork_cache.mjs')],check=True)
    subprocess.run(['node','--check',str(here/'artwork-cache.js')],check=True)
    settings=(pkg.parent/'settings'/'SpicetifySettingsScreen.java').read_text()
    assert settings.count('        if (!any) {\n            TextView empty')==1
    assert 'MyWavePort;->openSettings(Landroid/app/Activity;)V' in (here/'standalone.py').read_text()
    assert 'requestDisallowInterceptTouchEvent(true)' in (here/'MyWavePort.java').read_text()
print('PASS: unchanged desktop engine and AI bytes, original React components, JS syntax, upstream menu anchors, queue wire adapter')
