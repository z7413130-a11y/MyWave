/* Android UI-only scheduling, never touches the recommendation/queue engine. */
function mwVisualVisible078(){return window.__mwVisualVisible!==false&&!document.hidden;}
function mwVisibleSnapshot078(read,set,interval){
  let last;const tick=()=>{if(!mwVisualVisible078())return;try{const next=read(),key=JSON.stringify(next);if(last!==key){last=key;set(next);}}catch(_){}};
  tick();const timer=setInterval(tick,interval);window.addEventListener('mywave-visual-visibility078',tick);document.addEventListener('visibilitychange',tick);
  return()=>{clearInterval(timer);window.removeEventListener('mywave-visual-visibility078',tick);document.removeEventListener('visibilitychange',tick);};
}
function mwVisualEnvelope078(smooth,target,dt){return {pulse:smooth.pulse+(target.pulse-smooth.pulse)*(1-Math.exp(-dt/(target.pulse>smooth.pulse?.085:.30))),level:smooth.level+(target.level-smooth.level)*(1-Math.exp(-dt/(target.level>smooth.level?.18:.65)))};}
function mwSamePalette078(a,b){return a===b||!!a&&!!b&&a.length===b.length&&a.every((v,i)=>v===b[i]);}

/* 0.7.16: a single lightweight, resolution-bounded surface. The idle glow and
   playing contours share a continuous phase. Color and form interpolate from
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
  function blob(x,y,r,color,strength){
    if(strength<.002)return;
    const g=ctx.createRadialGradient(x,y,0,x,y,r);g.addColorStop(0,mwRGBA716(color,strength));g.addColorStop(.24,mwRGBA716(color,strength*.82));g.addColorStop(.52,mwRGBA716(color,strength*.35));g.addColorStop(.76,mwRGBA716(color,strength*.08));g.addColorStop(1,mwRGBA716(color,0));ctx.fillStyle=g;ctx.fillRect(x-r,y-r,r*2,r*2);
  }
  function contour(t,j,cx,cy,r,ink,alpha){
    if(alpha<.005)return;
    const spin=t*.18+j*1.9,angleOffset=j*1.35;
    ctx.beginPath();
    const n=86;
    for(let i=0;i<=n;i++){
      const a=i/n*Math.PI*2;
      // Independent, low-frequency harmonic movements form a changing soft ribbon,
      // not a rotating circular ring. Both center and shape drift continuously.
      const k=1+.22*Math.sin(3*a+spin*2.7+angleOffset)+.15*Math.sin(5*a-spin*1.6+j)+.11*Math.cos(2*a-spin*3.1);
      const x=cx+Math.cos(a+angleOffset)*r*k+Math.sin(2*a+spin)*r*.13;
      const y=cy+Math.sin(a+angleOffset)*r*k*.90+Math.cos(3*a-spin)*r*.10;
      if(i===0)ctx.moveTo(x,y);else ctx.lineTo(x,y);
    }
    ctx.closePath();ctx.lineJoin='round';ctx.lineCap='round';
    // Low-opacity broad strokes plus a blurred inner line give a soft luminous
    // filament without a full-canvas CSS filter or hard neon edges.
    const layers=[[.32,.018],[.25,.026],[.19,.039],[.14,.056],[.10,.078],[.068,.11],[.041,.16],[.021,.22]];
    for(const [width,a] of layers){ctx.lineWidth=Math.max(.7,r*width);ctx.strokeStyle=mwRGBA716(ink,alpha*a);ctx.stroke();}
  }
  function draw(ts){
    if(!w||!h||dead)return false;const moving=update(ts);
    ctx.clearRect(0,0,w,h);const t=phase,cx=w*.5,cy=h*.46,m=Math.min(w,h);
    const p=idle.map((v,i)=>mwMix716(v,cover[i],active));
    const pulse=Math.max(0,Math.min(1,Number(signal.pulse)||0));
    // Idle: vivid, soft Spotify greens, with a drifting asymmetric cloud above
    // the Play control. Playing: more subdued artwork-derived illumination.
    const drift=Math.sin(t*.51),sway=Math.cos(t*.43);
    blob(cx+m*.075*drift,cy-m*.20,m*.72,p[2],.54-.25*active);
    blob(cx-m*.12+m*.07*sway,cy-m*.15,m*.56,p[0],.73-.43*active);
    blob(cx+m*.09+m*.07*drift,cy-m*.20,m*.49,p[1],.82-.50*active);
    blob(cx+m*.13,cy+m*.09+m*.06*sway,m*.59,p[3],.50-.22*active);
    blob(cx-m*.09,cy+m*.24,m*.47,p[4],.38-.12*active);
    // A restrained light core leaves the white title and artwork readable.
    const accent=mwMix716(p[5],[255,255,255],.36);
    blob(cx+m*.03,cy-m*.14,m*.30,p[5],(.22-.14*active));
    const r=m*(.29+.012*pulse),a=active*(.84+.10*pulse);
    contour(t,0,cx+m*.055*Math.sin(t*.43),cy-m*.025+m*.04*Math.cos(t*.51),r,accent,a);
    contour(t+.9,1,cx-m*.09+m*.05*Math.cos(t*.37),cy+m*.04+m*.035*Math.sin(t*.52),r*.84,mwMix716(p[0],accent,.55),a*.57);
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
