/* Android UI-only scheduling, never touches the recommendation/queue engine. */
function mwVisualVisible078(){return window.__mwVisualVisible!==false&&!document.hidden;}
function mwVisibleSnapshot078(read,set,interval){
  let last;const tick=()=>{if(!mwVisualVisible078())return;try{const next=read(),key=JSON.stringify(next);if(last!==key){last=key;set(next);}}catch(_){}};
  tick();const timer=setInterval(tick,interval);window.addEventListener('mywave-visual-visibility078',tick);document.addEventListener('visibilitychange',tick);
  return()=>{clearInterval(timer);window.removeEventListener('mywave-visual-visibility078',tick);document.removeEventListener('visibilitychange',tick);};
}
function mwVisualEnvelope078(smooth,target,dt){return {pulse:smooth.pulse+(target.pulse-smooth.pulse)*(1-Math.exp(-dt/(target.pulse>smooth.pulse?.085:.30))),level:smooth.level+(target.level-smooth.level)*(1-Math.exp(-dt/(target.level>smooth.level?.18:.65)))};}
function mwSamePalette078(a,b){return a===b||!!a&&!!b&&a.length===b.length&&a.every((v,i)=>v===b[i]);}
