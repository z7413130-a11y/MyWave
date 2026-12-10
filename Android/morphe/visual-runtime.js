/* Android UI-only scheduling, never touches the recommendation/queue engine. */
function mwVisualVisible078(){return window.__mwVisualVisible!==false&&!document.hidden;}
function mwVisibleSnapshot078(read,set,interval){
  let last;const tick=()=>{if(!mwVisualVisible078())return;try{const next=read(),key=JSON.stringify(next);if(last!==key){last=key;set(next);}}catch(_){}};
  tick();const timer=setInterval(tick,interval);window.addEventListener('mywave-visual-visibility078',tick);document.addEventListener('visibilitychange',tick);
  return()=>{clearInterval(timer);window.removeEventListener('mywave-visual-visibility078',tick);document.removeEventListener('visibilitychange',tick);};
}
function mwVisualEnvelope078(smooth,target,dt){return {pulse:smooth.pulse+(target.pulse-smooth.pulse)*(1-Math.exp(-dt/(target.pulse>smooth.pulse?.085:.30))),level:smooth.level+(target.level-smooth.level)*(1-Math.exp(-dt/(target.level>smooth.level?.18:.65)))};}
function mwSamePalette078(a,b){return a===b||!!a&&!!b&&a.length===b.length&&a.every((v,i)=>v===b[i]);}

/* 0.7.17: a single lightweight, resolution-bounded surface. The idle glow and
   playing color volumes share a continuous phase. Color and form interpolate from
   what is actually on screen, even during fast skips or reversed transitions. */
const MW_IDLE_PALETTE716=['#087a43','#1ed760','#0a472c','#0da969','#11984e','#63ef9b'];
function mwRGB716(hex){return [1,3,5].map(i=>parseInt(hex.slice(i,i+2),16));}
function mwMix716(a,b,t){return a.map((v,i)=>v+(b[i]-v)*t);}
function mwEase716(t){t=Math.max(0,Math.min(1,t));return t*t*(3-2*t);}
function mwRGBA716(rgb,alpha){return `rgba(${rgb.map(v=>Math.max(0,Math.min(255,Math.round(v)))).join(',')},${Math.max(0,Math.min(1,alpha))})`;}
function mwWaveRenderer716(canvas,initial){
  const ctx=canvas.getContext('2d',{alpha:true});
  if(!ctx)return {setPalette(){},setPlaying(){},setVisible(){},setPerformance(){},setTransitions(){},setSignal(){},dispose(){}};
  const hero=canvas.parentElement.parentElement;
  const idle=MW_IDLE_PALETTE716.map(mwRGB716),valid=p=>Array.isArray(p)&&p.length===6&&p.every(c=>/^#[0-9a-f]{6}$/i.test(c));
  let palette=initial.slice(),cover=palette.map(mwRGB716),target=cover.map(c=>c.slice()),colorStart=cover.map(c=>c.slice()),colorAt=0;
  let colorTransitions=true;
  let active=0,activeStart=0,activeTarget=0,activeAt=0,phase=0,signal={pulse:0,level:0},visible=true,cheap=false,dead=false,raf=0,last=0,lastDraw=0,w=0,h=0;
  const media=window.matchMedia?.('(prefers-reduced-motion: reduce)');
  const reduced=()=>!!media?.matches;
  const now=()=>performance.now();
  const duration=760,colorDuration=900;
  const publish=()=>palette.forEach((v,i)=>hero.style.setProperty('--mw-cover-'+i,v));publish();
  function update(ts){
    const p=reduced()?1:mwEase716((ts-activeAt)/duration);active=activeStart+(activeTarget-activeStart)*p;
    const c=reduced()||!colorTransitions?1:mwEase716((ts-colorAt)/colorDuration);cover=colorStart.map((v,i)=>mwMix716(v,target[i],c));
    return p<1||c<1;
  }
  function resize(){
    if(dead)return;const rect=canvas.getBoundingClientRect();if(!rect.width||!rect.height)return;
    // A soft glow needs no physical-pixel-size render target. Bound both axes.
    const scale=Math.min(1,420/rect.width,540/rect.height);const nw=Math.max(1,Math.round(rect.width*scale)),nh=Math.max(1,Math.round(rect.height*scale));
    if(nw!==w||nh!==h){w=canvas.width=nw;h=canvas.height=nh;draw(now());}wake();
  }
  // Every layer is a filled, feathered volume. No path strokes, closed outline,
  // sharp inner edge or high-frequency filament. The gradients overlap rather
  // than follow the perimeter of a ring, so the light reads as moving silk.
  function cloud(x,y,rx,ry,angle,color,strength){
    if(strength<.002)return;
    ctx.save();ctx.translate(x,y);ctx.rotate(angle);ctx.scale(rx,ry);
    const g=ctx.createRadialGradient(0,0,0,0,0,1);
    g.addColorStop(0,mwRGBA716(color,strength));
    g.addColorStop(.22,mwRGBA716(color,strength*.89));
    g.addColorStop(.46,mwRGBA716(color,strength*.54));
    g.addColorStop(.70,mwRGBA716(color,strength*.20));
    g.addColorStop(.88,mwRGBA716(color,strength*.035));
    g.addColorStop(1,mwRGBA716(color,0));
    ctx.fillStyle=g;ctx.fillRect(-1,-1,2,2);ctx.restore();
  }
  function rich(c){
    // Keep the hue of the artwork, but avoid the nearly white highlight used
    // by the old contour renderer. Preserve neutral covers as neutral.
    const max=Math.max(...c),min=Math.min(...c),mean=(max+min)/2;
    if(max-min<10)return c.slice();
    return c.map(v=>Math.max(0,Math.min(255,mean+(v-mean)*1.24)));
  }
  function draw(ts){
    if(!w||!h||dead)return false;const moving=update(ts);
    ctx.clearRect(0,0,w,h);const t=phase,cx=w*.5,cy=h*.49,m=Math.min(w,h);
    const p=idle.map((v,i)=>mwMix716(v,rich(cover[i]),active));
    const pulse=Math.max(0,Math.min(1,Number(signal.pulse)||0));
    const d=Math.sin(t*.53),e=Math.cos(t*.41),f=Math.sin(t*.37+1.6);
    const dark=c=>mwMix716(c,[0,0,0],.73);
    // Expansive deep chromatic atmosphere extending behind the controls.
    cloud(cx+m*.04*d,cy-m*.05,m*.94,h*.72,-.16,dark(p[2]),.87);
    cloud(cx-m*.23,cy+m*.05,m*.79,h*.62,.23,dark(p[0]),.80);
    cloud(cx+m*.22,cy+m*.15,m*.77,h*.61,-.34,dark(p[3]),.70);
    // Wide swaths provide volume, with alternating light and shade. Keep the
    // playing background deep instead of washing it out with a bright gradient.
    cloud(cx-m*.24+m*.12*d,cy-m*.23+m*.12*f,m*.58,m*.67,.55+.23*e,p[0],.61-.40*active);
    cloud(cx+m*.25+m*.09*e,cy-m*.23+m*.09*d,m*.57,m*.63,-.72+.22*f,p[1],.72-.45*active);
    cloud(cx+m*.07+m*.14*f,cy+m*.05+m*.10*e,m*.66,m*.42,-.45+.32*d,p[3],.53-.24*active+.035*pulse);
    cloud(cx-m*.24+m*.10*e,cy+m*.23+m*.12*d,m*.63,m*.40,.63+.30*f,p[4],.48-.23*active);
    cloud(cx+m*.26+m*.09*d,cy+m*.25+m*.10*f,m*.55,m*.42,-.61+.28*e,p[2],.40-.17*active);
    // Shadows between the overlapping volumes make them look like soft folds,
    // instead of a single uniform color patch. No outline is drawn or traced.
    cloud(cx-m*.12+m*.07*f,cy-m*.13+m*.09*e,m*.38,m*.27,-.55+.28*d,dark(p[2]),.47*active);
    cloud(cx+m*.04+m*.10*d,cy+m*.25+m*.08*f,m*.42,m*.26,-.77+.30*e,dark(p[0]),.49*active);
    // The light passes through an open, curved mass: broad lobes blend into
    // each other and taper in both directions. Never follow a closed perimeter.
    const lit=mwMix716(p[5],p[1],.26),soft=mwMix716(p[4],p[3],.32);
    const curl=.15*d, rise=.10*e;
    cloud(cx-m*.34+m*curl,cy+m*(.08+rise),m*.33,m*.25,-.60+.35*f,soft,.09+.11*active);
    cloud(cx-m*.08+m*curl,cy+m*(-.10+rise),m*.37,m*.20,-.68+.27*f,lit,.10+.23*active);
    cloud(cx+m*.16+m*curl,cy+m*(-.19+rise),m*.32,m*.20,.09+.42*f,lit,.09+.19*active);
    cloud(cx+m*.34+m*.08*e,cy+m*(-.05+rise),m*.26,m*.25,.73+.31*d,soft,.09+.12*active);
    cloud(cx+m*.20+m*.10*e,cy+m*(.17+.09*d),m*.41,m*.24,-.43+.34*f,lit,.10+.20*active+.035*pulse);
    cloud(cx-m*.13+m*.10*f,cy+m*(.30+.09*d),m*.40,m*.24,.18+.28*e,soft,.11+.13*active);
    return moving;
  }
  function wake(){if(!dead&&visible&&!raf&&w&&h)raf=requestAnimationFrame(frame);}
  function frame(ts){raf=0;if(dead||!visible)return;
    // 30 fps rendering, continuous time and one animation clock. Do not accrue
    // elapsed background time, which would otherwise jump the shape on return.
    if(lastDraw&&ts-lastDraw<31){wake();return;}
    const dt=last?Math.min(.067,(ts-last)/1000):0;last=lastDraw=ts;
    if(!cheap&&!reduced())phase+=dt*(.40+.75*active);
    const moving=draw(ts);
    if(!cheap&&!reduced()||moving)wake();else last=lastDraw=0;
  }
  const ro=typeof ResizeObserver==='function'?new ResizeObserver(resize):null;ro?.observe(canvas);window.addEventListener('resize',resize);
  const preferenceChanged=()=>{if(visible){draw(now());wake();}};media?.addEventListener?.('change',preferenceChanged);
  resize();
  return {
    setPalette(p){if(dead||!valid(p)||mwSamePalette078(palette,p))return;const ts=now();update(ts);palette=p.slice();colorStart=cover.map(c=>c.slice());target=palette.map(mwRGB716);colorAt=ts;publish();if(visible){draw(ts);wake();}},
    setPlaying(v){const next=v?1:0;if(dead||next===activeTarget)return;const ts=now();update(ts);activeStart=active;activeTarget=next;activeAt=ts;if(visible){draw(ts);wake();}},
    setVisible(v){if(dead)return;visible=!!v;if(!visible){cancelAnimationFrame(raf);raf=0;last=lastDraw=0;}else{draw(now());wake();}},
    setPerformance(v){cheap=!!v;if(visible){draw(now());wake();}},
    setTransitions(v){colorTransitions=!!v;if(visible){draw(now());wake();}},
    setSignal(v){signal={pulse:Number(v?.pulse)||0,level:Number(v?.level)||0};if(!cheap&&!reduced())wake();},
    // Read-only diagnostics used by regression tests.
    snapshot(){return {active,phase,palette:palette.slice(),cover:cover.map(c=>c.slice()),visible,pending:!!raf};},
    dispose(){dead=true;cancelAnimationFrame(raf);raf=0;ro?.disconnect();window.removeEventListener('resize',resize);media?.removeEventListener?.('change',preferenceChanged);}
  };
}
