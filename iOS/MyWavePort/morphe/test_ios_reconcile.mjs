import assert from 'node:assert/strict';
import vm from 'node:vm';
import fs from 'node:fs';
const src=fs.readFileSync(new URL('./ios-reconcile.js',import.meta.url),'utf8');
async function scenario(op,args,before,after,ok=true){
  let calls=0,polls=0;const ctx=vm.createContext({window:{__myWaveProfile070:{ready:true}},router:'real-session',state:before,pollInFlight:null,setTimeout:f=>f(),rpc:async()=>{calls++},poll:async()=>{ctx.state=polls++===0?before:after;return true;}});
  vm.runInContext(src,ctx);const run=ctx.command(op,args);
  if(ok)await run;else await assert.rejects(run,/подтвердил/);
  assert.equal(calls,1,'never retry a native mutation');
}
const old={uri:'a',uid:'old',provider:'queue'}, added={uri:'b',uid:'new',provider:'queue'};
const before={queueVisible:true,next:[old],data:{item:{uri:'a'}},playing:true};
await scenario('add',{items:[{uri:'b'}]},before,{...before,next:[old,added]});
await scenario('add',{items:[{uri:'b'}]},before,{...before,next:[old,{...added,provider:'unknown'}]},false);
await scenario('add',{items:[{uri:'a'}]},before,before,false);
await scenario('remove',{items:[old]},before,{...before,next:[]});
await scenario('remove',{items:[old]},before,before,false);
await scenario('play',{uri:'b'},before,{...before,data:{item:{uri:'b'}}});
await scenario('play',{uri:'b'},before,before,false);
console.log('PASS: iOS queue confirmation, unknown provider, duplicate URI, removal, play, no repeated mutation');
