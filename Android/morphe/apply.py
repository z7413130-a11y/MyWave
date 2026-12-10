"""Apply the MyWave port to the exact upstream snapshot (not a prebuilt APK)."""
from pathlib import Path
import sys, subprocess, base64, textwrap, re
root=Path(__file__).resolve().parents[1]
up=Path(sys.argv[1]).resolve()
rev='81dd47540b02b4c02ffb2588392048e9322d1c5e'
if (up/'.git').exists():
    assert subprocess.check_output(['git','-C',str(up),'rev-parse','HEAD'],text=True).strip()==rev
pkg=up/'extensions/extension/src/main/java/app/spicetify/extension/spotify/extensions'
registry=pkg/'Extensions.java'
s=registry.read_text()
assert 'MyWavePort' not in s, 'Use the clean pinned upstream; Wave must not be registered as a playback entry in Settings'
# Build from the original PC code; the old preview is not packaged.
from build_desktop import build
react_dir=root/'morphe'/'node_modules'
react=(react_dir/'react/umd/react.production.min.js').read_text()
reactdom=(react_dir/'react-dom/umd/react-dom.production.min.js').read_text()
js='\n;\n'.join([react,reactdom,(root/'morphe/android-adapter.js').read_text(),build()])
css=(root/'desktop-093/style.css').read_text()+'\n'+(root/'morphe/mobile.css').read_text()
assert '</script' not in js.lower()
html='''<!doctype html><html lang="ru"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover"><meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src data: https://i.scdn.co https://mosaic.scdn.co https://image-cdn-ak.spotifycdn.com https://image-cdn-fa.spotifycdn.com https://seed-mix-image.spotifycdn.com; connect-src 'none'; base-uri 'none'; form-action 'none'"><style>'''+css+'''</style></head><body><div id="mywave-root"></div><section id="mywave-settings-shell" hidden><header><button type="button" aria-label="Назад" onclick="MyWaveAndroid.closeSettings()">‹</button><h1>MyWave</h1></header><div id="mywave-preferences" hidden></div></section><script>'''+js+'''</script></body></html>'''
encoded=base64.b64encode(html.encode()).decode()
chunks=textwrap.wrap(encoded,8000)
java='package app.spicetify.extension.spotify.extensions;\nfinal class MyWavePage { static String html() { StringBuilder b = new StringBuilder();\n'+''.join('b.append("'+c+'");\n' for c in chunks)+'return new String(android.util.Base64.decode(b.toString(), android.util.Base64.DEFAULT), java.nio.charset.StandardCharsets.UTF_8); } }\n'
for name in ['MyWavePort.java','MyWaveQueue.java','MyWaveAccount.java']:
    (pkg/name).write_bytes((root/'morphe'/name).read_bytes())
bridge=pkg/'PlayerBridge.java'
b=bridge.read_text(); marker='    private PlayerBridge() {}'
assert b.count(marker)==1 and 'myWaveIdentity' not in b
b=b.replace(marker,marker+'''
    // Opaque identity changes with the actual native router. No Spotify token exposed.
    static String myWaveIdentity() { CosmosRouter current = router; return current == null || destroyed(current) ? "" : MyWaveAccount.identity(Integer.toHexString(System.identityHashCode(current))); }
''')
bridge.write_text(b)
# Only configuration is exposed inside Spotify's existing Spicetify settings.
settings=pkg.parent/'settings'/'SpicetifySettingsScreen.java'
text=settings.read_text()
marker='        if (!any) {\n            TextView empty'
assert text.count(marker)==1
text=text.replace(marker,'        if (app.spicetify.extension.spotify.extensions.MyWavePort.isInstalled()) {\n            any = true;\n            SpotifyStyle.categoryRow(content, "encore_icon_edit_24", "MyWave",\n                "ru".equals(java.util.Locale.getDefault().getLanguage()) ? "Настройки волны и ИИ" : "Wave and AI preferences",\n                view -> app.spicetify.extension.spotify.extensions.MyWavePort.openSettings(activity));\n        }\n'+marker)
settings.write_text(text)
from patch_menus import patch as patch_menus
patch_menus(pkg/'ExtensionMenus.java')
(pkg/'MyWavePage.java').write_text(java)
# Smali is compiled by upstream assembleNativeSettings and included by settingsPatch.
patchdir=up/'patches/src/main/kotlin/app/spicetify/patches/spotify/extensions'
(patchdir/'MyWavePatch.kt').write_text((root/'morphe/MyWavePatch.kt').read_text())
# Do not install unrelated stock-screen modifications by default. They remain optional.
for rel in ['ads/BrandAdsPatch.kt','ads/PlayerAdCardsPatch.kt','home/HomePinsPatch.kt',
            'navigation/PremiumTabPatch.kt','theme/ThemePatch.kt','privacy/SharingLinksPatch.kt',
            'extensions/ExtensionsPatch.kt']:
    f=patchdir.parent/rel
    code=f.read_text()
    assert code.count('default = true,')==1, rel
    f.write_text(code.replace('default = true,','default = false,'))

patchtests=up/'patches/src/test/kotlin/app/spicetify/patches/spotify/extensions'
patchtests.mkdir(parents=True,exist_ok=True)
(patchtests/'MyWavePatchTest.kt').write_text((root/'morphe/MyWavePatchTest.kt').read_text())
smali=up/'patches/src/main/smali'
menu_bridge=smali/'MenuBridge.smali'
m=menu_bridge.read_text(); old='    :icon\n\n    # v0 the action'
assert m.count(old)==1
m=m.replace(old,'    :icon\n    const-string v0, "mywave_seed"\n    invoke-virtual {v0, v9}, Ljava/lang/String;->equals(Ljava/lang/Object;)Z\n    move-result v0\n    if-eqz v0, :icon_done\n    sget-object p3, Lp/sbz;->c:Lp/sbz;\n    :icon_done\n\n    # v0 the action')
menu_bridge.write_text(m)
for src in sorted((root/'morphe/nativebridge').glob('*.smali')):
    dest=smali/src.name
    assert not dest.exists(), f'Use a clean pinned upstream: {dest}'
    dest.write_bytes(src.read_bytes())
assert registry.read_text() == s
assert 'MyWave' not in (pkg/'ActivityTracker.java').read_text()
print('MyWave native model, route, Fragment and stock label wired into independently selectable Morphe patch')
