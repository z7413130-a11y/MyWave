/* Android UI-only scheduling, never touches the recommendation/queue engine. */
function mwVisualVisible078(){return window.__mwVisualVisible!==false&&!document.hidden;}
function mwVisibleSnapshot078(read,set,interval){
  let last;const tick=()=>{if(!mwVisualVisible078())return;try{const next=read(),key=JSON.stringify(next);if(last!==key){last=key;set(next);}}catch(_){}};
  tick();const timer=setInterval(tick,interval);window.addEventListener('mywave-visual-visibility078',tick);document.addEventListener('visibilitychange',tick);
  return()=>{clearInterval(timer);window.removeEventListener('mywave-visual-visibility078',tick);document.removeEventListener('visibilitychange',tick);};
}
function mwVisualEnvelope078(smooth,target,dt){return {pulse:smooth.pulse+(target.pulse-smooth.pulse)*(1-Math.exp(-dt/(target.pulse>smooth.pulse?.085:.30))),level:smooth.level+(target.level-smooth.level)*(1-Math.exp(-dt/(target.level>smooth.level?.18:.65)))};}
function mwSamePalette078(a,b){return a===b||!!a&&!!b&&a.length===b.length&&a.every((v,i)=>v===b[i]);}

/* Android palette banks: rasterize fixed gradients, fade only their opacity.
   Never recolor a visible bank mid-transition. One pending target (latest wins). */
function mwPaletteBanks079(stage,initial,options={}){
  const duration=options.duration??720;
  const defer=options.defer??((fn,ms)=>setTimeout(fn,ms));
  const cancel=options.cancel??clearTimeout;
  const reduced=options.reduced??(()=>window.matchMedia?.('(prefers-reduced-motion: reduce)').matches);
  const hero=stage.parentElement;
  const valid=p=>Array.isArray(p)&&p.length===6&&p.every(c=>/^#[0-9a-f]{6}$/i.test(c));
  let current=initial.slice(),desired=current,active='a',timer=null,dead=false;
  function write(bank,p){p.forEach((v,i)=>stage.style.setProperty('--mw-bank-'+bank+i,v));}
  function publish(p){p.forEach((v,i)=>hero.style.setProperty('--mw-cover-'+i,v));}
  write('a',current);write('b',current);publish(current);
  stage.classList.add('mw-palette-banks079');
  stage.classList.remove('mw-palette-b079');
  function run(){
    if(dead||timer!==null||mwSamePalette078(current,desired))return;
    const target=desired.slice(),next=active==='a'?'b':'a';
    write(next,target);
    // Force the newly prepared, hidden bank to take effect before opacity changes.
    void stage.offsetWidth;
    stage.classList.toggle('mw-palette-b079',next==='b');
    const finish=()=>{timer=null;if(dead)return;active=next;current=target;publish(current);run();};
    if(reduced()){finish();return;}
    timer=defer(finish,duration+50);
  }
  return {set(p){if(dead||!valid(p))return;desired=p.slice();run();},dispose(){dead=true;if(timer!==null)cancel(timer);timer=null;}};
}
