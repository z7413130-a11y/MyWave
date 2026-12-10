  // Keep the visual palette outside React; do not restart the animated clouds.
  const paletteBanks079=useRef(null),paletteRequest079=useRef(0);
  useEffect(()=>{const stage=orbRef.current?.parentElement;if(!stage)return;const banks=mwPaletteBanks079(stage,MW_DEFAULT_PALETTE);paletteBanks079.current=banks;return()=>{banks.dispose();paletteBanks079.current=null;};},[]);
  useEffect(()=>{const request=++paletteRequest079.current;const banks=paletteBanks079.current;if(!banks)return;
    if(!ui.coverColors){banks.set(MW_DEFAULT_PALETTE);return;}
    if(!now.image)return;
    const stop=mwLoadCoverPalette(now.image,p=>{if(request===paletteRequest079.current)banks.set(p);},true);
    return()=>{++paletteRequest079.current;stop?.();};
  },[now.uri,now.image,ui.coverColors]);
  const [visualVisible,setVisualVisible]=useState(mwVisualVisible078);
  useEffect(()=>{const sync=()=>setVisualVisible(mwVisualVisible078());sync();window.addEventListener('mywave-visual-visibility078',sync);document.addEventListener('visibilitychange',sync);return()=>{window.removeEventListener('mywave-visual-visibility078',sync);document.removeEventListener('visibilitychange',sync);};},[]);
  const [orbVisible,setOrbVisible]=useState(true);
  useEffect(()=>{const stage=orbRef.current?.parentElement,root=rootRef.current?.parentElement;if(!stage||!root||typeof IntersectionObserver!=='function')return;const io=new IntersectionObserver(entries=>setOrbVisible(entries[0].isIntersecting),{root,threshold:0});io.observe(stage);return()=>io.disconnect();},[]);
  const renderMotion=visualVisible&&orbVisible;
  // Track transitions sometimes report a brief pause. Don't brake CSS clouds on
  // that transient report. Actual pauses still brake with the original easing.
  const [motionPlaying,setMotionPlaying]=useState(waveRunning&&playing);
  useEffect(()=>{if(waveRunning&&playing){setMotionPlaying(true);return;}const timer=setTimeout(()=>setMotionPlaying(false),260);return()=>clearTimeout(timer);},[waveRunning,playing]);
  useEffect(()=>mwCloudMotion(orbRef.current,renderMotion&&motionPlaying&&!ui.performance,motionRate,1.22),[renderMotion,motionPlaying,ui.performance]);
  // One persistent animation clock while visible; changing URI only changes the
  // target, not the clock, CSS phase or current envelope. Cache negative responses
  // briefly as well as valid timelines, without involving recommendation data.
  const signalRef=useRef({uri:'',timeline:null,running:false,playing:false,enabled:false});
  const wakeRing=useRef(()=>{});
  const signals=signalRef.current;
  signals.running=waveRunning;signals.playing=playing;signals.enabled=ui.bass&&!ui.performance;
  useEffect(()=>{
    const uri=now.uri;signals.uri=uri;signals.timeline=null;
    if(!renderMotion||!motionPlaying||!signals.enabled||!MW_URI.test(uri)||typeof Spicetify.getAudioData!=='function')return;
    let alive=true;const cache=audioCache.current;const entry=cache.get(uri);
    if(entry&&(entry.value||Date.now()-entry.at<60000)){signals.timeline=entry.value;wakeRing.current();return;}
    Promise.resolve().then(()=>Spicetify.getAudioData(uri)).then(mwAudioTimeline).catch(()=>null).then(value=>{if(!alive)return;cache.set(uri,{value,at:Date.now()});if(cache.size>12)cache.delete(cache.keys().next().value);signals.timeline=value;wakeRing.current();});
    return()=>{alive=false;};
  },[now.uri,renderMotion,motionPlaying,ui.bass,ui.performance]);
  useEffect(()=>{
    const orb=orbRef.current;if(!orb||!renderMotion)return;
    if(window.matchMedia?.('(prefers-reduced-motion: reduce)').matches)return;
    let frame=0,last=0,source='',lastPulse='',lastEnergy='';let smooth={...ringEnvelope7318.current};
    const sourceUpdate=v=>{if(v!==source){source=v;setVisualSource(old=>old===v?old:v);}};
    const tick=ts=>{
      frame=0;if(ts-last<15){frame=requestAnimationFrame(tick);return;}
      const dt=last?Math.min(.10,(ts-last)/1000):.033;last=ts;
      const s=signalRef.current;let target={pulse:0,level:0};
      if(s.enabled&&s.running&&s.playing&&s.uri){let seconds=0;try{seconds=(P.getProgress()||0)/1000;}catch(_){}target=mwRingSignal7318(s.timeline,seconds);sourceUpdate(s.timeline?'Ритм · анализ Spotify':'Свободное движение · нет аудиоданных');}
      else sourceUpdate('Пульсация приостановлена');
      smooth=mwVisualEnvelope078(smooth,target,dt);ringEnvelope7318.current=smooth;
      const pulse=mwClamp(smooth.pulse,0,1.35).toFixed(3),energy=mwClamp(smooth.level,0,1).toFixed(3);
      if(pulse!==lastPulse){lastPulse=pulse;orb.style.setProperty('--mw-pulse',pulse);}
      if(energy!==lastEnergy){lastEnergy=energy;orb.style.setProperty('--mw-ring-energy7318',energy);}
      if((s.enabled&&s.running&&s.playing&&s.timeline)||Math.abs(smooth.pulse-target.pulse)>.0005||Math.abs(smooth.level-target.level)>.0005)frame=requestAnimationFrame(tick);
    };
    const wake=()=>{if(!frame){last=0;frame=requestAnimationFrame(tick);}};wakeRing.current=wake;wake();return()=>{wakeRing.current=()=>{};cancelAnimationFrame(frame);};
  },[renderMotion]);
  useEffect(()=>wakeRing.current(),[waveRunning,playing,now.uri,ui.bass,ui.performance]);
