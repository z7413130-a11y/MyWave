#!/usr/bin/env python3
from pathlib import Path
import sys, subprocess, shutil, hashlib, json
p=Path(__file__).resolve().parent
sys.path.insert(0,str(p/'morphe'))
from build_desktop import build,mobile_styles
out=Path(sys.argv[1]) if len(sys.argv)>1 else p/'generated'
out.mkdir(parents=True,exist_ok=True)
m=p/'morphe'; n=m/'node_modules'
core=build(); css=mobile_styles(); (out/'mywave-core.js').write_text(core); (out/'mywave.css').write_text(css)
# Keep generated Android core byte-for-byte; only the transport's platform entry is replaced.
transport=(m/'android-adapter.js').read_text().replace('window.MyWaveAndroid','window.MyWaveIOS',1)
(out/'ios-adapter.js').write_text(transport)
for name in ['artwork-cache.js','mobile-gestures.js','ios-transport.js','ios-settings.js']:
    shutil.copyfile(m/name,out/name)
for package in ['react','react-dom']:
    src=n/package/'umd'/f'{package}.production.min.js'
    if not src.is_file(): raise SystemExit('Missing pinned React 18.3.1: run npm ci in MyWavePort/morphe')
    shutil.copyfile(src,out/src.name)
    shutil.copyfile(n/package/'LICENSE',out/f'{package}-LICENSE.txt')
(out/'ios.css').write_text('''html,body{background:#121212;color:#fff} .mw-ios-prefs{position:fixed;inset:0;z-index:2147483647;overflow:auto;background:#121212;color:#fff;padding:18px;font:16px -apple-system,sans-serif}.mw-ios-prefs label{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:14px 0;border-bottom:1px solid #333}.mw-ios-prefs input:not([type=checkbox]),.mw-ios-prefs select{max-width:60%;min-width:0;background:#282828;color:#fff;border:1px solid #555;border-radius:8px;padding:9px;font-size:16px}.mw-ios-prefs input[type=checkbox]{accent-color:#1ed760;width:24px;height:24px}.mw-ios-prefs button{background:#1ed760;color:#121212;border:0;border-radius:24px;padding:12px 18px;font-weight:600;margin:6px}.mw-ios-prefs p{color:#b3b3b3}''')
scripts=['react.production.min.js','react-dom.production.min.js','artwork-cache.js','ios-transport.js','ios-adapter.js','mobile-gestures.js','mywave-core.js','ios-settings.js']
# Local-only resources. API calls run via the explicit native bridge.
(out/'index.html').write_text('''<!doctype html><html lang="ru"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover"><meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'self'; style-src 'self' 'unsafe-inline'; img-src data: https://i.scdn.co https://mosaic.scdn.co https://image-cdn-ak.spotifycdn.com https://image-cdn-fa.spotifycdn.com https://seed-mix-image.spotifycdn.com; connect-src 'none'; base-uri 'none'; form-action 'none'"><link rel="stylesheet" href="mywave.css"><link rel="stylesheet" href="ios.css"></head><body><div id="mywave-root"></div>'''+''.join(f'<script src="{s}"></script>' for s in scripts)+'</body></html>')
for s in scripts: subprocess.run(['node','--check',str(out/s)],check=True)
print('Core SHA256:',hashlib.sha256(core.encode()).hexdigest())
