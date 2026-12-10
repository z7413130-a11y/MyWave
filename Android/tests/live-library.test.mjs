import test from 'node:test';
import assert from 'node:assert/strict';
import {createMobileController} from '../mobile/controller.mjs';
import {nativeHost} from '../mobile/native-host.mjs';
test('native real-library contract ranks only returned saved tracks; does not launch playback', async()=>{
 let played=0, requested;const store=new Map();const candidates=Array.from({length:8},(_,i)=>({track:{uri:'spotify:track:'+String(i).padStart(22,'0'),name:'Saved '+i,artists:[{name:'Artist '+i}]},known:true,saved:true,source:'saved'}));
 const native={accountId:()=> 'ephemeral-session',getItem:(a,k)=>store.get(k),setItem:(a,k,v)=>store.set(k,v),getCandidates:(a,r)=>{requested=JSON.parse(r);return JSON.stringify(candidates);},playSelection:()=>{played++;}};
 const c=createMobileController(nativeHost(native));c.setPrefs({mode:'known'});const ranked=await c.preview({kind:'personal',count:6});
 assert.equal(requested.prefs.mode,'known');assert.ok(ranked.length>0&&ranked.length<=6);assert.ok(ranked.every(x=>candidates.some(y=>y.track.uri===x.track.uri)));assert.equal(played,0);
});
