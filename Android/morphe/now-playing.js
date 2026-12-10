/* Android-only controls. The desktop engine and the background orb are unchanged. */
function MyWaveNowPlaying712({now,playing,running,busy,onToggle,onError,onVisualIntent,largePlay,modeControl,aiControl}){
 const R=Spicetify.React,h=R.createElement,P=Spicetify.Player;
 const motion=R.useRef(null),lastUri=R.useRef(now.uri?now.uri+':'+(now.uid||''):''),liveUri=R.useRef(now.uri),alive=R.useRef(true),pending=R.useRef(false);
 const [liked,setLiked]=R.useState(null),[saving,setSaving]=R.useState(false),[broken,setBroken]=R.useState('');
 const [playTarget,setPlayTarget]=R.useState(null),playRequest=R.useRef(null),membershipVersion=R.useRef(0);
 const realTrack=/^spotify:track:[A-Za-z0-9]{22}$/.test(now.uri);
 const active=!!((playTarget??playing)&&now.uri);
 const handleToggle=()=>{
   if(busy||playRequest.current)return;
   if(!running||!now.uri){onToggle();return;}
   const wanted=!playing,request={wanted};playRequest.current=request;setPlayTarget(wanted);onVisualIntent?.(wanted);
   P.setPlaying(wanted).catch(e=>{if(alive.current)onError('Spotify не выполнил действие: '+e.message);}).finally(()=>{if(playRequest.current===request){playRequest.current=null;if(alive.current){setPlayTarget(null);onVisualIntent?.(null);}}});
 };
 // Acknowledged native events remain the source of truth. If rejected, the
 // optimistic presentation returns to the real state; no fabricated engine event.
 const large=R.cloneElement(largePlay,{onClick:handleToggle,'aria-pressed':active,'aria-busy':busy||playTarget!==null,'aria-label':busy?'Подбираем музыку':running?(active?'Пауза':'Продолжить воспроизведение'):'Запустить волну'},playTarget!==null?h('span',{className:'mw-play-swap735','aria-hidden':true},h('span',{className:'mw-play-state735 is-current735'},mwPlayIcon711(R,active))):largePlay.props.children);
 liveUri.current=now.uri;
 R.useEffect(()=>{alive.current=true;return()=>{alive.current=false;};},[]);
 R.useLayoutEffect(()=>{
  const el=motion.current,old=lastUri.current,key=now.uri?now.uri+':'+(now.uid||''):'';
  if(!key)return;lastUri.current=key;
  if(!el||!old||old===key)return;
  const hero=el.closest('.mw-mobile-hero-main'),dir=Number(hero?.dataset.mwSwipeDirection)||0;
  window.__mwTrackConfirmed712?.(el,dir);
 },[now.uri,now.uid]);
 // Read the collection service for the exact displayed URI. Never treat a
 // delayed player snapshot as confirmation of an unsuccessful mutation.
 R.useEffect(()=>{
   const uri=now.uri;let cancelled=false;setLiked(null);
   const query=()=>{const ticket=++membershipVersion.current;P.getHeartForTrack(uri).then(v=>{if(!cancelled&&!pending.current&&liveUri.current===uri&&membershipVersion.current===ticket)setLiked(v);}).catch(()=>{});};
   if(realTrack)query();
   let lastNative=!!P.getHeart();
   const sync=()=>{if(P.data?.item?.uri!==uri||!realTrack)return;const next=!!P.getHeart();if(next===lastNative)return;lastNative=next;if(!pending.current)query();};
   P.addEventListener('onprogress',sync);P.addEventListener('songchange',sync);
   return()=>{cancelled=true;membershipVersion.current++;P.removeEventListener('onprogress',sync);P.removeEventListener('songchange',sync);};
 },[now.uri]);
 const toggleLike=async()=>{
   const uri=now.uri;if(pending.current||!realTrack)return;
   pending.current=true;membershipVersion.current++;setSaving(true);
   try{const before=await P.getHeartForTrack(uri);
     if(!alive.current||liveUri.current!==uri)return;
     const actual=await P.setHeart(uri,!before);
     if(alive.current&&liveUri.current===uri)setLiked(actual);
   }catch(e){if(alive.current&&liveUri.current===uri)onError('Spotify не сохранил изменение медиатеки: '+e.message);}
   finally{pending.current=false;if(alive.current){setSaving(false);if(liveUri.current!==uri&&/^spotify:track:[A-Za-z0-9]{22}$/.test(liveUri.current)){const current=liveUri.current,ticket=++membershipVersion.current;P.getHeartForTrack(current).then(v=>{if(alive.current&&liveUri.current===current&&membershipVersion.current===ticket&&!pending.current)setLiked(v);}).catch(()=>{});}}}
 };
 // Subscribe to the presentation-only preloader. A confirmed upcoming URI can
 // reuse its already decoded image even if the native metadata has not caught up.
 const artCache=window.__mwArtwork715;
 const subscribe=R.useCallback(fn=>artCache?.subscribe(uri=>{if(!uri||uri===now.uri)fn();})||(()=>{}),[artCache,now.uri]);
 const snapshot=R.useCallback(()=>artCache?.source(now.uri)||'', [artCache,now.uri]);
 const prefetched=R.useSyncExternalStore(subscribe,snapshot,snapshot);
 const coverUrl=prefetched||now.image||'';
 const validCover=coverUrl&&broken!==coverUrl;
 return h('div',{className:'mw-hero-actions733 mw-player713'+(active?' mw-now-active713':''),role:'group','aria-label':'Управление волной'},
   h('div',{className:'mw-track-motion712',ref:motion},
     h('div',{className:'mw-hero-heading733 mw-player-heading713'},h('h2',{className:'mw-player-heading-text713 mw-player-heading715','aria-label':active?(now.title||'Моя волна'):'Моя волна'},h('span',{className:'mw-heading-idle715','aria-hidden':active},'Моя волна'),h('span',{className:'mw-heading-track715','aria-hidden':!active},now.title||'Моя волна'))),
     h('div',{className:'mw-player-stage713'},
       h('div',{className:'mw-player-large713',ref:node=>{if(node)node.inert=active;},'aria-hidden':active},large),
       h('div',{className:'mw-player-cover713','aria-hidden':!active},h('div',{className:'mw-track-art712'},validCover?h('img',{key:coverUrl,src:coverUrl,alt:'',draggable:false,loading:'eager',decoding:'async',fetchpriority:'high',onLoad:()=>setBroken(v=>v===coverUrl?'':v),onError:()=>setBroken(coverUrl)}):h('svg',{viewBox:'0 0 24 24',width:32,height:32,fill:'none',stroke:'currentColor',strokeWidth:1.6,'aria-hidden':true},h('path',{d:'M9 18V5l12-2v13M9 18c0 3-6 4-6 0s6-4 6 0m12-2c0 3-6 4-6 0s6-4 6 0'})))),
       aiControl?h('div',{className:'mw-player-ai713'},aiControl):null
     )
   ),
   h('div',{className:'mw-track-controls712 mw-player-row713'},
     h('button',{type:'button',className:'mw-track-round712 mw-player-small713',disabled:busy||!active,tabIndex:active?0:-1,'aria-hidden':!active,onClick:handleToggle,'aria-busy':playTarget!==null,'aria-label':'Пауза'},mwPlayIcon711(R,true)),
     h('div',{className:'mw-player-mode713'},modeControl),
     h('button',{type:'button',className:'mw-track-round712 mw-player-save713'+(liked?' is-liked712':''),disabled:!active||saving||!realTrack,tabIndex:active?0:-1,'aria-hidden':!active,onClick:toggleLike,'aria-busy':saving,'aria-pressed':liked===true,'aria-label':liked?'Удалить из любимых':'Добавить в любимые'},h('svg',{viewBox:'0 0 24 24',width:25,height:25,fill:'none','aria-hidden':true},h('circle',{cx:12,cy:12,r:10,fill:liked?'#1ed760':'none',stroke:liked?'#1ed760':'currentColor',strokeWidth:1.8}),h('path',{d:liked?'m7 12 3.2 3.2L17 8.5':'M7.5 12h9M12 7.5v9',stroke:liked?'#080808':'currentColor',strokeWidth:1.8,strokeLinecap:'round',strokeLinejoin:'round'})))
   )
 );
}
