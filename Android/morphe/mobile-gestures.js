/* Mobile presentation only. The existing Spotify player performs the track change. */
(()=>{'use strict';
 const gestures=new WeakMap(), suppressed=new WeakMap(), commands=new WeakSet();
 const horizontal=(dx,dy)=>Math.abs(dx)>Math.abs(dy)*1.45;
 window.__mwHeroGestureProps=(enabled,skip)=>({
  onPointerDown(e){if(!e.isPrimary||e.pointerType!=='touch'||!enabled())return;gestures.set(e.currentTarget,{id:e.pointerId,x:e.clientX,y:e.clientY,horizontal:false});},
  onPointerMove(e){const el=e.currentTarget,g=gestures.get(el);if(!g||g.id!==e.pointerId)return;const dx=e.clientX-g.x,dy=e.clientY-g.y;if(!g.horizontal&&Math.abs(dy)>12&&!horizontal(dx,dy)){gestures.delete(el);return;}if(!g.horizontal&&Math.abs(dx)>16&&horizontal(dx,dy)){g.horizontal=true;try{el.setPointerCapture(e.pointerId);}catch(_){}}},
  onPointerCancel(e){gestures.delete(e.currentTarget);},
  onPointerUp(e){const el=e.currentTarget,g=gestures.get(el);gestures.delete(el);if(!g||g.id!==e.pointerId)return;const dx=e.clientX-g.x,dy=e.clientY-g.y;if(g.horizontal||Math.abs(dx)>20&&horizontal(dx,dy))suppressed.set(el,performance.now()+400);if(Math.abs(dx)<55||!horizontal(dx,dy)||!enabled()||commands.has(el))return;commands.add(el);Promise.resolve().then(()=>skip(Math.sign(dx))).catch(err=>console.warn('MyWave gesture:',err)).finally(()=>commands.delete(el));},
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
