import assert from 'node:assert/strict';
import {createRequire} from 'node:module';
const require=createRequire(import.meta.url);
const {createArtworkCache,coverFrom,imageUrl}=require('./artwork-cache.js');
const uri=i=>'spotify:track:'+String(i).padStart(22,'0');
const cdn=i=>'https://i.scdn.co/image/'+String(i).padStart(40,'0');
const flush=()=>new Promise(r=>setImmediate(r));
const requested=[],decoded=[],waiting=[];
class MockImage {
 set src(value){this._src=value;requested.push(value);queueMicrotask(()=>{this.naturalWidth=300;this.onload?.();});}
 decode(){decoded.push(this._src);return Promise.resolve();}
}
const cache=createArtworkCache({ImageClass:MockImage,resolve:u=>new Promise(r=>waiting.push({uri:u,resolve:r}))});
const metadata=i=>({album:{images:[{url:cdn(i+100),width:640},{url:cdn(i),width:300},{url:cdn(i+200),width:64}]}});
const state=(i,next,prev=[])=>({data:{item:{uri:uri(i),metadata:{image_url:'spotify:image:'+String(i).padStart(40,'0')}}},queueVisible:true,next:next.map(i=>({uri:uri(i)})),prev:prev.map(i=>({uri:uri(i)}))});
const notifications=[];cache.subscribe(u=>notifications.push(u));
assert.equal(imageUrl('https://unrelated.example/test.jpg'),'');assert.equal(imageUrl('http://i.scdn.co/image/abc'),'');assert.equal(coverFrom(metadata(1)),cdn(1));
cache.observe(state(1,[2,3,4,5],[0]),'alice');await flush();
assert.equal(cache.get(uri(1)),cdn(1));assert.deepEqual(waiting.map(x=>x.uri),[uri(2),uri(3)],'two prefetch workers');
// Polling the same native state does not create duplicate jobs.
cache.observe(state(1,[2,3,4,5],[0]),'alice');await flush();assert.equal(waiting.length,2);
waiting.shift().resolve(metadata(2));await flush();assert.equal(cache.get(uri(2)),cdn(2));assert.equal(waiting.length,2);assert.equal(waiting[1].uri,uri(4));
waiting.shift().resolve(metadata(3));await flush();assert.equal(waiting[1].uri,uri(0));
// A confirmed track change uses the already decoded cover and never looks up the wrong URI.
cache.observe(state(2,[3,4],[1]),'alice');assert.equal(cache.source(uri(2)),cdn(2));assert.equal(cache.get(uri(2)),cdn(2));assert.equal(requested.filter(x=>x===cdn(2)).length,1);
// An account change prevents late replies from being reused.
cache.reset('bob');assert.equal(cache.get(uri(2)),'');for(const j of waiting.splice(0))j.resolve(metadata(9));await flush();assert.equal(cache.get(uri(4)),'');
assert.ok(decoded.includes(cdn(2)));assert.ok(notifications.includes(uri(2)));
// Errors do not cause an endless prefetch loop.
let attempts=0;const failure=createArtworkCache({ImageClass:MockImage,resolve:async()=>{attempts++;throw Error('offline');}});
failure.observe(state(1,[2]),'alice');await flush();await flush();failure.observe(state(1,[2]),'alice');await flush();assert.equal(attempts,1);
console.log('PASS: native current artwork, medium-size CDN, bounded prefetch, decoded cache, deduplication, identity reset, retry backoff');
