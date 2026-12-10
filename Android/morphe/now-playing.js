/* Android-only controls. The desktop engine and the background orb are unchanged. */
function MyWaveNowPlaying712({now,playing,busy,onToggle,onError,largePlay,modeControl,aiControl}){
 const R=Spicetify.React,h=R.createElement,P=Spicetify.Player;
 const motion=R.useRef(null),lastUri=R.useRef(now.uri?now.uri+':'+(now.uid||''):''),liveUri=R.useRef(now.uri),alive=R.useRef(true),pending=R.useRef(false),confirmed=R.useRef(null);
 const [liked,setLiked]=R.useState(()=>!!P.getHeart()),[saving,setSaving]=R.useState(false),[broken,setBroken]=R.useState('');
 liveUri.current=now.uri;
 R.useEffect(()=>{alive.current=true;return()=>{alive.current=false;};},[]);
 R.useLayoutEffect(()=>{
  const el=motion.current,old=lastUri.current,key=now.uri?now.uri+':'+(now.uid||''):'';
  if(!key)return;lastUri.current=key;
  if(!el||!old||old===key)return;
  const hero=el.closest('.mw-mobile-hero-main'),dir=Number(hero?.dataset.mwSwipeDirection)||0;
  window.__mwTrackConfirmed712?.(el,dir);
 },[now.uri,now.uid]);
 R.useEffect(()=>{
   confirmed.current=null;setLiked(!!P.getHeart());
   const sync=()=>{
     if(P.data?.item?.uri!==now.uri)return;
     const native=!!P.getHeart(),v=confirmed.current;
     if(v&&v.uri===now.uri&&Date.now()<v.until&&native!==v.value)return;
     confirmed.current=null;setLiked(native);
   };
   P.addEventListener('onprogress',sync);P.addEventListener('songchange',sync);
   return()=>{P.removeEventListener('onprogress',sync);P.removeEventListener('songchange',sync);};
 },[now.uri]);
 const toggleLike=async()=>{
   const uri=now.uri;if(pending.current||!/^spotify:track:[A-Za-z0-9]{22}$/.test(uri))return;
   const value=!liked;pending.current=true;setSaving(true);
   try{await P.setHeart(uri,value);if(alive.current&&liveUri.current===uri){confirmed.current={uri,value,until:Date.now()+8000};setLiked(value);}}
   catch(e){if(alive.current)onError('Spotify не сохранил изменение медиатеки: '+e.message);}
   finally{pending.current=false;if(alive.current)setSaving(false);}
 };
 const validCover=now.image&&broken!==now.image;
 const active=!!(playing&&now.uri);
 const realTrack=/^spotify:track:[A-Za-z0-9]{22}$/.test(now.uri);
 return h('div',{className:'mw-hero-actions733 mw-player713'+(active?' mw-now-active713':''),role:'group','aria-label':'Управление волной'},
   h('div',{className:'mw-track-motion712',ref:motion},
     h('div',{className:'mw-hero-heading733 mw-player-heading713'},h('h2',{key:active?(now.uri||'playing'):'paused',className:'mw-player-heading-text713','aria-live':'polite'},active?(now.title||'Моя волна'):'Моя волна')),
     h('div',{className:'mw-player-stage713'},
       h('div',{className:'mw-player-large713',ref:node=>{if(node)node.inert=active;},'aria-hidden':active},largePlay),
       h('div',{className:'mw-player-cover713','aria-hidden':!active},h('div',{className:'mw-track-art712'},validCover?h('img',{key:now.image,src:now.image,alt:'',draggable:false,onError:()=>setBroken(now.image)}):h('svg',{viewBox:'0 0 24 24',width:32,height:32,fill:'none',stroke:'currentColor',strokeWidth:1.6,'aria-hidden':true},h('path',{d:'M9 18V5l12-2v13M9 18c0 3-6 4-6 0s6-4 6 0m12-2c0 3-6 4-6 0s6-4 6 0'})))),
       aiControl?h('div',{className:'mw-player-ai713'},aiControl):null
     )
   ),
   h('div',{className:'mw-track-controls712 mw-player-row713'},
     h('button',{type:'button',className:'mw-track-round712 mw-player-small713',disabled:busy||!active,tabIndex:active?0:-1,'aria-hidden':!active,onClick:onToggle,'aria-label':'Пауза'},mwPlayIcon711(R,true)),
     h('div',{className:'mw-player-mode713'},modeControl),
     h('button',{type:'button',className:'mw-track-round712 mw-player-save713'+(liked?' is-liked712':''),disabled:!active||saving||!realTrack,tabIndex:active?0:-1,'aria-hidden':!active,onClick:toggleLike,'aria-pressed':liked,'aria-label':liked?'Удалить из любимых':'Добавить в любимые'},h('svg',{viewBox:'0 0 24 24',width:25,height:25,fill:'none','aria-hidden':true},h('circle',{cx:12,cy:12,r:10,fill:liked?'#1ed760':'none',stroke:liked?'#1ed760':'currentColor',strokeWidth:1.8}),h('path',{d:liked?'m7 12 3.2 3.2L17 8.5':'M7.5 12h9M12 7.5v9',stroke:liked?'#080808':'currentColor',strokeWidth:1.8,strokeLinecap:'round',strokeLinejoin:'round'})))
   )
 );
}
