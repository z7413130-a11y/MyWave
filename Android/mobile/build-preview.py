from pathlib import Path
import re
root=Path(__file__).resolve().parent.parent
files=['core/ranking.mjs','core/host.mjs','mobile/controller.mjs','mobile/demo-host.mjs','mobile/native-host.mjs','mobile/ui.mjs']
# All files are local, known source modules. Remove only their top-level imports/exports.
js='\n'.join(re.sub(r'^import .*?;\s*$', '', (root/p).read_text(),flags=re.M).replace('export function ','function ').replace('export const ','const ') for p in files)
assert '</script' not in js.lower()
html=(root/'mobile/preview.html').read_text().replace('/* BUNDLE */',js)
(root/'MyWave-preview.html').write_text(html,encoding='utf-8')
