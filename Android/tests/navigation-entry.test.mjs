import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const read = name => readFileSync(new URL('../morphe/'+name,import.meta.url),'utf8');
test('MyWave has only a navigation entry, not a settings port',()=>{
  const page=read('MyWavePort.java'),nav=read('MyWaveNavigation.java'),apply=read('apply.py');
  assert.doesNotMatch(page,/extends Port|settingsRows|SpotifyStyle|Extensions\.isOn|void onSwitch/);
  assert.doesNotMatch(nav,/Extensions\.isOn|MyWavePort\.ID|static void switched/);
  assert.doesNotMatch(apply,/registry\.write_text/);
  assert.match(nav,/MyWavePort\.openFromTab\(activity/);
  assert.match(apply,/MyWaveNavigation\.resumed\(activity\)/);
  assert.match(nav,/library==search\+1/);
  assert.match(page,/private static Dialog openPage\(Activity host/);
});
