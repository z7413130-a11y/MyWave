/* Android-only controls. The desktop engine and the background orb are unchanged. */
function MyWaveNowPlaying712({now,playing,busy,onToggle,onError}){
 const R=Spicetify.React,h=R.createElement,P=Spicetify.Player;
 const motion=R.useRef(null),lastUri=R.useRef(now.uri),liveUri=R.useRef(now.uri),alive=R.useRef(true),pending=R.useRef(false),confirmed=R.useRef(null);
 const [liked,setLiked]=R.useState(()=>!!P.getHeart()),[saving,setSaving]=R.useState(false),[broken,setBroken]=R.useState('');
 liveUri.current=now.uri;
 R.useEffect(()=>{alive.current=true;return()=>{alive.current=false;};},[]);
 R.useLayoutEffect(()=>{
  const el=motion.current,old=lastUri.current;lastUri.current=now.uri;
  if(!el||!old||old===now.uri)return;
  const hero=el.closest('.mw-mobile-hero-main'),dir=Number(hero?.dataset.mwSwipeDirection)||0;
  if(hero){delete hero.dataset.mwSwipeDirection;delete hero.dataset.mwSwipePending;}
  window.__mwTrackConfirmed712?.(el,dir);
 },[now.uri]);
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
 return h('div',{className:'mw-mobile-now712',role:'group','aria-label':'Текущий трек'},
   h('div',{className:'mw-track-motion712',ref:motion},
     h('div',{className:'mw-track-art712'},validCover?h('img',{src:now.image,alt:'',draggable:false,onError:()=>setBroken(now.image)}):h('svg',{viewBox:'0 0 24 24',width:32,height:32,fill:'none',stroke:'currentColor',strokeWidth:1.6,'aria-hidden':true},h('path',{d:'M9 18V5l12-2v13M9 18c0 3-6 4-6 0s6-4 6 0m12-2c0 3-6 4-6 0s6-4 6 0'}))),
     h('div',{className:'mw-track-controls712'},
       h('button',{type:'button',className:'mw-track-round712',disabled:busy,onClick:onToggle,'aria-label':playing?'Пауза':'Продолжить воспроизведение'},mwPlayIcon711(R,playing)),
       h('div',{className:'mw-track-title712','aria-live':'polite'},now.title||'Текущий трек'),
       h('button',{type:'button',className:'mw-track-round712'+(liked?' is-liked712':''),disabled:saving||!/^spotify:track:[A-Za-z0-9]{22}$/.test(now.uri),onClick:toggleLike,'aria-pressed':liked,'aria-label':liked?'Удалить из любимых':'Добавить в любимые'},h('svg',{viewBox:'0 0 24 24',width:23,height:23,fill:liked?'currentColor':'none',stroke:'currentColor',strokeWidth:1.8,strokeLinejoin:'round','aria-hidden':true},h('path',{d:'M12 20.5 4.1 12.7C-1 7.6 6 1.5 12 7c6-5.5 13 0.6 7.9 5.7Z'})))
     )
   )
 );
}
