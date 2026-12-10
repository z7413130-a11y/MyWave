/* Android transport for the unmodified desktop MyWave engine. No recommendation logic here. */
(()=>{'use strict';
 const native=window.MyWaveAndroid, pending=new Map(), listeners=new Map();const menus=[];let seq=0, state=null, account='', accountReady=false, router='', pollInFlight=null;
 function rpc(op,args={}){return new Promise((resolve,reject)=>{const id=String(++seq),timer=setTimeout(()=>{pending.delete(id);reject(Error('Spotify bridge timeout: '+op));},35000);pending.set(id,{resolve,reject,timer});try{native.request(id,op,JSON.stringify(args));}catch(e){clearTimeout(timer);pending.delete(id);reject(e);}});}
 window.__mwReply=(id,raw)=>{const p=pending.get(id);if(!p)return;pending.delete(id);clearTimeout(p.timer);try{const r=JSON.parse(raw);if(r.ok)p.resolve(r.value);else p.reject(Object.assign(Error(r.error||'Spotify bridge error'),{status:r.status||0}));}catch(e){p.reject(e);}};
 const artwork=window.__mwCreateArtwork715?.({resolve:uri=>rpc('artwork',{uri})});window.__mwArtwork715=artwork;
 const prefix=()=> 'mywave:profile:'+encodeURIComponent(account)+':';
 window.__myWaveProfile070={get id(){return account;},get ready(){return accountReady&&!!account&&native.identity()===router;},getItem(k){return this.ready?localStorage.getItem(prefix()+k):null;},setItem(k,v){if(!this.ready)throw Error('account');localStorage.setItem(prefix()+k,v);},removeItem(k){if(!this.ready)throw Error('account');localStorage.removeItem(prefix()+k);}};
 let profileBusy=false;
 async function verifyAccount(){if(profileBusy)return;const r=native.identity();if(!r){accountReady=false;return;}if(account&&router!==r){accountReady=false;artwork?.reset('');native.reload();return;}if(accountReady&&account&&router===r)return;profileBusy=true;try{const me=await rpc('profile');if(native.identity()!==r)return;if(typeof me?.id!=='string'||!me.id)return;if(account&&account!==me.id){accountReady=false;artwork?.reset('');native.reload();return;}account=me.id;router=r;accountReady=true;}catch(e){if(!account||router!==r)accountReady=false;}finally{profileBusy=false;}}
 window.__mwRetryAccount=verifyAccount;
 const emit=(type)=>{for(const f of [...(listeners.get(type)||[])])try{f({type,data:state?.data});}catch(e){console.warn(e);}};
 const P={get data(){return state?.data||{};},getProgress(){return state?Math.max(0,Math.min(state.duration,state.position+(state.playing?Date.now()-state.at:0))):0;},getDuration(){return state?.duration||0;},getHeart(){return !!state?.liked;},isPlaying(){return !!state?.playing;},addEventListener(t,f){if(!listeners.has(t))listeners.set(t,new Set());listeners.get(t).add(f);},removeEventListener(t,f){listeners.get(t)?.delete(f);},async playUri(uri){await command('play',{uri});},async togglePlay(){await command(P.isPlaying()?'pause':'resume');},async setPlaying(wanted){if(typeof wanted!=='boolean')throw Error('Unsupported playback state');await setPlayback714(wanted);},async next(){await command('next');},async back(){await command('back');},async getHeartForTrack(uri){if(!/^spotify:track:[A-Za-z0-9]{22}$/.test(uri))throw Error('Unsupported track URI');return libraryCall714('liked',{uri});},async setHeart(uri,liked){if(!/^spotify:track:[A-Za-z0-9]{22}$/.test(uri)||typeof liked!=='boolean')throw Error('Unsupported track URI');const actual=await libraryCall714('like',{uri,liked});if(actual!==liked)throw Error('Spotify не подтвердил изменение медиатеки');return actual;}};
 function applyState(s){if(!s)return;const old=state;state={...s,at:Date.now()};artwork?.observe(state,router);if(old?.data?.item?.uri===state.data?.item?.uri&&old?.data?.item?.album?.images){state.data.item.album=old.data.item.album;state.data.item.artists=old.data.item.artists;}if(old?.data?.item?.uri!==state.data?.item?.uri||old?.data?.item?.uid!==state.data?.item?.uid||old?.data?.playback_id!==state.data?.playback_id)emit('songchange');if(old?.playing!==state.playing)emit('onplaypause');emit('onprogress');const uri=state.data?.item?.uri;if(uri&&uri!==old?.data?.item?.uri&&/^spotify:track:[A-Za-z0-9]{22}$/.test(uri))rpc('get',{url:'https://api.spotify.com/v1/tracks/'+uri.split(':').pop()}).then(t=>{if(state?.data?.item?.uri===uri&&t?.album){state.data.item.album=t.album;if(t.artists)state.data.item.artists=t.artists;artwork?.observe(state,router);emit('songchange');}}).catch(()=>{});}

 async function poll(){
   if(pollInFlight||!window.__myWaveProfile070.ready)return;
   pollInFlight=(async()=>{
     try{const s=await rpc('state');if(s&&window.__myWaveProfile070.ready){applyState(s);return true;}return false;}
     catch(_){state=null;}
     finally{pollInFlight=null;}
   })();
   return pollInFlight;
 }
 async function skipTrack(op){
   if(!window.__myWaveProfile070.ready)throw Error('Spotify account unavailable');
   const before=state?.data?.item, identity=router;
   await rpc(op);
   // Only the swipe waits for a new snapshot. Never reissue a native skip.
   for(let attempt=0;attempt<5;attempt++){
     await pollInFlight;
     if(!window.__myWaveProfile070.ready||router!==identity)throw Error('Spotify account unavailable');
     await poll();
     if(!window.__myWaveProfile070.ready||router!==identity)throw Error('Spotify account unavailable');
     const item=state?.data?.item;
     if(item?.uri&&(item.uri!==before?.uri||item.uid!==before?.uid))return;
     if(attempt<4)await new Promise(resolve=>setTimeout(resolve,150));
   }
   throw Error('Spotify не подтвердил переключение трека');
 }
 window.__mwSwipeTrack713=dir=>skipTrack(dir<0?'next':'back');
 async function setPlayback714(wanted){
   if(!window.__myWaveProfile070.ready)throw Error('Spotify account unavailable');
   const identity=router;await rpc(wanted?'resume':'pause');
   for(let i=0;i<5;i++){
     if(!window.__myWaveProfile070.ready||router!==identity)throw Error('Spotify account unavailable');
     await pollInFlight;
     const fresh=await poll();
     if(!window.__myWaveProfile070.ready||router!==identity)throw Error('Spotify account unavailable');
     if(fresh&&state?.playing===wanted)return;
     if(i<4)await new Promise(r=>setTimeout(r,150));
   }
   throw Error('Spotify не подтвердил состояние воспроизведения');
 }
 async function libraryCall714(op,args){
   if(!window.__myWaveProfile070.ready)throw Error('Spotify account unavailable');
   const identity=router,v=await rpc(op,args);
   if(!window.__myWaveProfile070.ready||router!==identity)throw Error('Spotify account unavailable');
   if(typeof v!=='boolean')throw Error('Spotify не подтвердил состояние медиатеки');
   return v;
 }
 async function command(op,args={}){if(!window.__myWaveProfile070.ready)throw Error('Spotify account unavailable');await rpc(op,args);await poll();}
 const S=window.Spicetify={React:window.React,ReactDOM:window.ReactDOM,Player:P,get Queue(){return state?.queueVisible?{nextTracks:state.next,prevTracks:state.prev}:undefined;},CosmosAsync:{get:url=>rpc('get',{url})},Platform:{LibraryAPI:{getTracks:({limit=100,offset=0}={})=>rpc('library',{limit,offset})},RootlistAPI:{getContents:()=>rpc('rootlist')},PlaylistAPI:{getContents:(uri,{limit=45,offset=0}={})=>rpc('library',{uri,limit,offset})},History:{location:{pathname:'/my-wave'},listen(){return ()=>{};},push(path){if(path==='/my-wave')this.location.pathname=path;}},LocalStorageAPI:{get namespace(){return accountReady?account:'';}}},Locale:{get _locale(){return navigator.language;}},ContextMenu:{Item:class{constructor(label,fn,visible){this.fn=fn;this.visible=visible;}register(){menus.push(this);}}},getAudioData:uri=>rpc('get',{url:'https://api.spotify.com/v1/audio-analysis/'+uri.split(':').pop()}),addToQueue:items=>command('add',{items}),removeFromQueue:items=>command('remove',{items}),showNotification:msg=>native.notify(String(msg).slice(0,300))};

 // Actual networking is performed by the native bridge. No Spotify token enters this WebView.
 window.fetch=async (url,options={})=>{if(options.signal?.aborted)throw new DOMException('Aborted','AbortError');let abort;const cancelled=new Promise((_,reject)=>{abort=()=>reject(new DOMException('Aborted','AbortError'));options.signal?.addEventListener('abort',abort,{once:true});});try{const r=await Promise.race([rpc('http',{url:String(url),method:options.method||'GET',headers:Object.fromEntries(new Headers(options.headers||{})),body:options.body||''}),cancelled]);return {ok:r.status>=200&&r.status<300,status:r.status,json:async()=>JSON.parse(r.body),text:async()=>r.body};}finally{options.signal?.removeEventListener('abort',abort);}};
 async function checkSeed(){if(!window.__myWaveProfile070.ready||!menus.length)return;try{const u=await rpc('seed');if(u)for(const m of menus){if(m.visible([u])){m.fn([u]);break;}}}catch(_){}}
 verifyAccount();setInterval(verifyAccount,2500);setInterval(poll,1200);setInterval(checkSeed,1000);
})();
