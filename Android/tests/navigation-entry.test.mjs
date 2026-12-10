import {test} from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
const read = name => readFileSync(new URL('../morphe/'+name,import.meta.url),'utf8');
test('Native model is injected before rendering and shares the original feature state',()=>{
  const patch=read('MyWavePatch.kt'),native=read('nativebridge/MyWaveNativeTabs.smali');
  for(const key of ['Lp/pgq0;','Lp/rip0;','Lp/l3l0;','insertRaw','insertRendered','Lp/pbq0;','Lp/jqz0;']) assert.ok(patch.includes(key),key);
  assert.match(native,/Lp\/rip0;->a\(Lp\/kip0;\)Lp\/neq0;/);
  assert.match(native,/spotify:find/);assert.match(native,/spotify:collection/);assert.match(native,/spotify:internal:mywave/);
  assert.match(native,/Lp\/sbz;->c:Lp\/sbz;/);
  assert.doesNotMatch(native,/LinearLayout|addView|findViewById/);
});
test('Native route and screen are included by the actual build, with no settings entry',()=>{
  const patch=read('MyWavePatch.kt'),apply=read('apply.py'),page=read('MyWavePort.java');
  assert.match(patch,/name = "MyWave"/);assert.match(patch,/default = false/);
  assert.match(patch,/dependsOn\(extensionsPatch, myWaveResourcesPatch\)/);
  assert.match(patch,/Lp\/mlh;.*"<init>"/);assert.match(patch,/onlyMine/);
  assert.match(patch,/Lp\/ggp0;/);assert.match(patch,/isWaveIntent/);
  assert.match(apply,/nativebridge.*glob\('\*\.smali'\)/);assert.doesNotMatch(apply,/registry\.write_text|tracker\.write_text|InstalledPatches\.myWave/);
  assert.match(read('nativebridge/MyWaveScreenFactory.smali'),/MyWaveFragment/);
  assert.match(read('nativebridge/MyWaveFragment.smali'),/MyWavePort;->createPage/);
  assert.match(read('nativebridge/MyWaveFragment.smali'),/MountedPage;->close/);
  assert.doesNotMatch(page,/new Dialog|extends Port|void onSwitch/);
});
