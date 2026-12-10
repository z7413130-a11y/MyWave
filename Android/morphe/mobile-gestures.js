/* Mobile presentation only. The existing Spotify player performs the track change. */
(()=>{'use strict';
 const gestures=new WeakMap(), suppressed=new WeakMap(), commands=new WeakSet(),animations=new WeakMap();let swipeSequence=0;
 const horizontal=(dx,dy)=>Math.abs(dx)>Math.abs(dy)*1.45;
 const content=el=>el.querySelector?.('.mw-track-motion712');
 const reduce=()=>!!window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;
 const cancel=el=>{const a=el&&animations.get(el);if(a){a.cancel();animations.delete(el);}};
 const move=(el,x)=>{if(!el)return;cancel(el);el.style.transform=`translate3d(${x}px,0,0)`;};
 const settle=(el,x=0)=>{if(!el)return;cancel(el);const from=el.style.transform||'translate3d(0,0,0)';el.style.transform=`translate3d(${x}px,0,0)`;if(!reduce()&&typeof el.animate==='function'){const a=el.animate([{transform:from},{transform:el.style.transform}],{duration:240,easing:'cubic-bezier(.18,.8,.25,1)'});animations.set(el,a);}};
 window.__mwTrackConfirmed712=(el,dir)=>{if(!el)return;cancel(el);el.style.transform='translate3d(0,0,0)';if(reduce()||typeof el.animate!=='function')return;const x=dir?-dir*Math.min(140,el.clientWidth*.42):0;const a=el.animate([{transform:`translate3d(${x}px,0,0)`,opacity:.25},{transform:'translate3d(0,0,0)',opacity:1}],{duration:280,easing:'cubic-bezier(.18,.8,.25,1)'});animations.set(el,a);};
 window.__mwHeroGestureProps=(enabled,skip)=>({
  onPointerDown(e){if(!e.isPrimary||e.pointerType!=='touch'||!enabled()||commands.has(e.currentTarget))return;const el=e.currentTarget;gestures.set(el,{id:e.pointerId,x:e.clientX,y:e.clientY,horizontal:false,lastX:e.clientX,lastAt:performance.now(),velocity:0});},
  onPointerMove(e){const el=e.currentTarget,g=gestures.get(el);if(!g||g.id!==e.pointerId)return;const dx=e.clientX-g.x,dy=e.clientY-g.y;if(!g.horizontal&&Math.abs(dy)>12&&!horizontal(dx,dy)){gestures.delete(el);return;}if(!g.horizontal&&Math.abs(dx)>16&&horizontal(dx,dy)){g.horizontal=true;try{el.setPointerCapture(e.pointerId);}catch(_){}}if(g.horizontal){const at=performance.now(),dt=at-g.lastAt;if(dt>0)g.velocity=(e.clientX-g.lastX)/dt;g.lastX=e.clientX;g.lastAt=at;const c=content(el);if(c)move(c,Math.max(-c.clientWidth*.75,Math.min(c.clientWidth*.75,dx)));}},
  onPointerCancel(e){const el=e.currentTarget,g=gestures.get(el);if(g?.horizontal)settle(content(el));gestures.delete(el);},
  onPointerUp(e){const el=e.currentTarget,g=gestures.get(el);gestures.delete(el);if(!g||g.id!==e.pointerId)return;const dx=e.clientX-g.x,dy=e.clientY-g.y;if(g.horizontal||Math.abs(dx)>20&&horizontal(dx,dy))suppressed.set(el,performance.now()+400);const c=content(el);const quick=Math.abs(dx)>30&&performance.now()-g.lastAt<100&&Math.abs(g.velocity)>.45;if((Math.abs(dx)<55&&!quick)||!horizontal(dx,dy)||!enabled()||commands.has(el)){if(g.horizontal)settle(c);return;}const dir=Math.sign(dx);if(c&&el.dataset){el.dataset.mwSwipeDirection=String(dir);el.dataset.mwSwipePending=String(++swipeSequence);settle(c,dir*Math.min(150,c.clientWidth*.52));}commands.add(el);
    // Never simulate a new track. Until the native songchange arrives, the old item returns to center.
    if(c){const ticket=el.dataset?.mwSwipePending;setTimeout(()=>{if(ticket&&el.dataset?.mwSwipePending===ticket){delete el.dataset.mwSwipePending;delete el.dataset.mwSwipeDirection;settle(c);}},900);Promise.resolve().then(()=>skip(dir)).catch(err=>console.warn('MyWave gesture:',err)).finally(()=>{commands.delete(el);});}else Promise.resolve().then(()=>skip(dir)).catch(err=>console.warn('MyWave gesture:',err)).finally(()=>commands.delete(el));},
  onClickCapture(e){if((suppressed.get(e.currentTarget)||0)>performance.now()){suppressed.delete(e.currentTarget);e.preventDefault();e.stopPropagation();}}
 });
 window.__mwAttachShade=main=>{
  if(!main)return;const root=main.parentElement;if(!root)return;
  let raf=0;const measure=()=>{raf=0;const extras=main.querySelector('.mw-extras070');const viewport=root.getBoundingClientRect();const height=extras?Math.max(0,Math.min(180,viewport.bottom-extras.getBoundingClientRect().top)):0;const opacity=Math.max(0,1-root.scrollTop/180);main.style.setProperty('--mw-focus-shade-height',height+'px');main.style.setProperty('--mw-focus-shade-opacity',String(opacity));};
  const schedule=()=>{if(!raf)raf=requestAnimationFrame(measure);};
  root.addEventListener('scroll',schedule,{passive:true});window.addEventListener('resize',schedule);const observer=typeof ResizeObserver==='function'?new ResizeObserver(schedule):null;observer?.observe(main);observer?.observe(root);schedule();
  return()=>{root.removeEventListener('scroll',schedule);window.removeEventListener('resize',schedule);observer?.disconnect();if(raf)cancelAnimationFrame(raf);};
 };
})();
