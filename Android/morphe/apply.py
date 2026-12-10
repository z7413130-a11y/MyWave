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
assert 'MyWavePort' not in s, 'Use the clean pinned upstream; MyWave must not be registered in Settings'
# Use unchanged portable ranker, controller and host plus a real-library-only UI.
modules=['core/ranking.mjs','core/host.mjs','mobile/controller.mjs','mobile/native-host.mjs']
js='\n'.join(re.sub(r'^import .*?;\s*$', '', (root/p).read_text(),flags=re.M).replace('export function ','function ').replace('export const ','const ') for p in modules)
js+='\n'+(root/'morphe/live-ui.js').read_text()
assert '</script' not in js.lower()
html=(root/'mobile/preview.html').read_text().replace('/* BUNDLE */',js)
encoded=base64.b64encode(html.encode()).decode()
chunks=textwrap.wrap(encoded,8000)
java='package app.spicetify.extension.spotify.extensions;\nfinal class MyWavePage { static String html() { StringBuilder b = new StringBuilder();\n'+''.join('b.append("'+c+'");\n' for c in chunks)+'return new String(android.util.Base64.decode(b.toString(), android.util.Base64.DEFAULT), java.nio.charset.StandardCharsets.UTF_8); } }\n'
(pkg/'MyWavePort.java').write_text((root/'morphe/MyWavePort.java').read_text())
(pkg/'MyWavePage.java').write_text(java)
(pkg/'MyWaveNavigation.java').write_text((root/'morphe/MyWaveNavigation.java').read_text())
# Independently selectable MyWave patch: only its execute block flips the compiled flag.
settings=pkg.parent/'settings'/'InstalledPatches.java'
f=settings.read_text()
marker='    public static boolean extensions() {'
assert f.count(marker)==1 and 'boolean myWave()' not in f
settings.write_text(f.replace(marker, '    public static boolean myWave() {\n        return false;\n    }\n\n'+marker))
patchdir=up/'patches/src/main/kotlin/app/spicetify/patches/spotify/extensions'
(patchdir/'MyWavePatch.kt').write_text((root/'morphe/MyWavePatch.kt').read_text())
patchtests=up/'patches/src/test/kotlin/app/spicetify/patches/spotify/extensions'
(patchtests/'MyWavePatchTest.kt').write_text((root/'morphe/MyWavePatchTest.kt').read_text())
tracker=pkg/'ActivityTracker.java'
t=tracker.read_text()
resume='        resumed = new WeakReference<>(activity);'
pause='        if (kept != null && kept.get() == activity) resumed = null;'
assert t.count(resume)==1 and t.count(pause)==1
flag='app.spicetify.extension.spotify.settings.InstalledPatches.myWave()'
tracker.write_text(t.replace(resume,resume+'\n        if ('+flag+') MyWaveNavigation.resumed(activity);').replace(pause,pause+'\n        if ('+flag+') MyWaveNavigation.paused(activity);'))
testdir=up/'extensions/extension/src/test/java/app/spicetify/extension/spotify/extensions'
testdir.mkdir(parents=True,exist_ok=True)
(testdir/'MyWaveNavigationTest.java').write_text((root/'morphe/MyWaveNavigationTest.java').read_text())
assert registry.read_text() == s
print('MyWave patch registered independently; depends on Spicetify extensions; no settings entry')
