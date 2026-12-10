/* Android presentation only. Warm decoded CDN covers for confirmed current/queue URIs.
 * Does not modify native player state, queue order, recommendation metadata or palette. */
(function(root){
 'use strict';
 const TRACK=/^spotify:track:[A-Za-z0-9]{22}$/;
 const HOSTS=new Set(['i.scdn.co','mosaic.scdn.co','image-cdn-ak.spotifycdn.com','image-cdn-fa.spotifycdn.com','seed-mix-image.spotifycdn.com']);
 function imageUrl(value){
  if(typeof value!=='string')return '';
  if(/^spotify:image:[a-f0-9]+$/i.test(value))return 'https://i.scdn.co/image/'+value.split(':').pop();
  try{const u=new URL(value);return u.protocol==='https:'&&HOSTS.has(u.hostname)&&!u.username&&!u.password?u.href:'';}catch(_){return '';}
 }
 function coverFrom(item){
  const m=item?.metadata||{};
  // Native current-track metadata is available with the player snapshot, without
  // waiting for /v1/tracks.  Prefer a normal/small image for the 88–108 CSS-px tile.
  const native=[m.image_url,m.image_large_url,m.image_small_url,m.image_xlarge_url].map(imageUrl).find(Boolean);
  if(native)return native;
  const images=(item?.album?.images||item?.images||[]);
  if(Array.isArray(images)){
   const sorted=images.filter(i=>imageUrl(i?.url||i?.uri)).slice().sort((a,b)=>{const size=i=>{const w=Number(i.width)||300;return w<240?1000+240-w:w-240;};return size(a)-size(b);});
   if(sorted.length)return imageUrl(sorted[0].url||sorted[0].uri);
  }
  return imageUrl(item?.image?.url||item?.image);
 }
 function createArtworkCache({resolve,ImageClass=root.Image,now=()=>Date.now(),limit=16,maxBackground=2}){
  const entries=new Map(), listeners=new Set(), jobs=new Map(), failures=new Map();let desired=[],current='',scope='',generation=0,background=0;
  const emit=uri=>{for(const fn of [...listeners])try{fn(uri);}catch(_){};};
  function reset(identity){if(identity===scope)return;scope=identity;generation++;entries.clear();failures.clear();jobs.clear();desired=[];current='';background=0;emit('');}
  function get(uri){const e=entries.get(uri);return e?.ready?e.url:'';}
  function source(uri){return entries.get(uri)?.url||'';}
  function trim(){for(const [uri,e] of entries){if(entries.size<=limit)break;if(uri!==current&&e.ready&&!desired.includes(uri))entries.delete(uri);}for(const [uri] of entries){if(entries.size<=limit)break;if(uri!==current&&!desired.includes(uri))entries.delete(uri);}while(failures.size>64)failures.delete(failures.keys().next().value);}
  function warm(uri,value,priority='low'){
   const url=imageUrl(value);if(!TRACK.test(uri||'')||!url||typeof ImageClass!=='function')return Promise.resolve('');
   const existing=entries.get(uri);if(existing){if(existing.ready||existing.url===url){if(priority==='high'&&existing.image)try{existing.image.fetchPriority='high';}catch(_){}return existing.promise;}}
   if(failures.get(uri+'|'+url)>now())return Promise.resolve('');
   const ticket=generation,img=new ImageClass(),record={url,image:img,ready:false,promise:null};let finish;
   record.promise=new Promise(r=>{finish=r;});entries.delete(uri);entries.set(uri,record);trim();emit(uri);
   const done=ok=>{if(entries.get(uri)!==record||ticket!==generation){finish('');return;}if(ok){record.ready=true;emit(uri);trim();finish(url);}else{entries.delete(uri);failures.set(uri+'|'+url,now()+15000);trim();emit(uri);finish('');}};
   let settled=false,timer;const complete=ok=>{if(settled)return;settled=true;clearTimeout(timer);img.onload=img.onerror=null;done(ok);};
   timer=setTimeout(()=>complete(false),10000);
   img.onload=()=>{if(typeof img.decode==='function'){Promise.resolve().then(()=>img.decode()).then(()=>complete(true),()=>complete(img.naturalWidth>0));}else complete(true);};
   img.onerror=()=>complete(false);try{img.decoding='async';img.fetchPriority=priority;img.src=url;}catch(_){complete(false);}return record.promise;
  }
  function prefetch(uri){if(!TRACK.test(uri||'')||entries.has(uri)||jobs.has(uri)||failures.get(uri)>now()||background>=maxBackground)return;
   const ticket=generation;let job; background++;
   job=Promise.resolve().then(()=>resolve(uri)).then(item=>{if(ticket!==generation)return '';const url=coverFrom(item);if(!url){failures.set(uri,now()+15000);return '';}return warm(uri,url,uri===current?'high':'low').then(loaded=>{if(!loaded&&ticket===generation)failures.set(uri,now()+15000);return loaded;});}).catch(()=>{if(ticket===generation)failures.set(uri,now()+15000);return '';}).finally(()=>{if(ticket!==generation)return;background--;if(jobs.get(uri)===job)jobs.delete(uri);trim();pump();});jobs.set(uri,job);
  }
  function pump(){for(const uri of desired){if(background>=maxBackground)break;prefetch(uri);}}
  function observe(snapshot,identity){
   reset(identity);if(!scope||typeof ImageClass!=='function')return;
   const item=snapshot?.data?.item;current=TRACK.test(item?.uri||'')?item.uri:'';
   if(current){const url=coverFrom(item);if(url)warm(current,url,'high');}
   const uri=x=>x?.contextTrack?.uri||x?.uri;
   // Only the nearest real upcoming/history entries. No reordering, no writes.
   const upcoming=snapshot?.queueVisible?(snapshot.next||[]).slice(0,3):[];
   const previous=snapshot?.queueVisible?(snapshot.prev||[]).slice(-1):[];
   desired=[...new Set([...upcoming,...previous].map(uri).filter(x=>TRACK.test(x||'')&&x!==current))];
   for(const e of [...upcoming,...previous]){const u=uri(e);const url=coverFrom(e?.contextTrack||e);if(url)warm(u,url,'low');}
   trim();pump();
  }
  return {observe,warm,get,source,coverFrom,subscribe(fn){listeners.add(fn);return()=>listeners.delete(fn);},reset};
 }
 root.__mwCreateArtwork715=createArtworkCache;
 if(typeof module!=='undefined'&&module.exports)module.exports={createArtworkCache,coverFrom,imageUrl};
})(typeof window==='undefined'?globalThis:window);
