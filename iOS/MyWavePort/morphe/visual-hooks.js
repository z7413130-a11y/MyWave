  // One persistent canvas and phase; visual state never alters the player engine.
  const waveRenderer716=useRef(null),paletteRequest716=useRef(0);
  const [visualIntent716,setVisualIntent716]=useState(null);
  useEffect(()=>{const canvas=orbRef.current;if(!canvas)return;
    const renderer=mwWaveRenderer716(canvas,MW_DEFAULT_PALETTE);waveRenderer716.current=renderer;
    return()=>{renderer.dispose();waveRenderer716.current=null;};
  },[]);
  useEffect(()=>{const request=++paletteRequest716.current,renderer=waveRenderer716.current;if(!renderer)return;
    if(!ui.coverColors){renderer.setPalette(MW_DEFAULT_PALETTE);return;}
    if(!now.image)return;
    const stop=mwLoadCoverPalette(now.image,p=>{if(request===paletteRequest716.current)renderer.setPalette(p);},true);
    return()=>{++paletteRequest716.current;stop?.();};
  },[now.uri,now.image,ui.coverColors]);
  const [visualVisible,setVisualVisible]=useState(mwVisualVisible078);
  useEffect(()=>{const sync=()=>setVisualVisible(mwVisualVisible078());sync();window.addEventListener('mywave-visual-visibility078',sync);document.addEventListener('visibilitychange',sync);return()=>{window.removeEventListener('mywave-visual-visibility078',sync);document.removeEventListener('visibilitychange',sync);};},[]);
  const [orbVisible,setOrbVisible]=useState(true);
  useEffect(()=>{const stage=orbRef.current?.parentElement,root=rootRef.current?.parentElement;if(!stage||!root||typeof IntersectionObserver!=='function')return;const io=new IntersectionObserver(entries=>setOrbVisible(entries[0].isIntersecting),{root,threshold:0});io.observe(stage);return()=>io.disconnect();},[]);
  const renderMotion=visualVisible&&orbVisible;
  const wantedVisual716=!!(waveRunning&&(visualIntent716??playing));
  useEffect(()=>{const renderer=waveRenderer716.current;if(!renderer)return;renderer.setVisible(renderMotion);renderer.setPerformance(ui.performance);renderer.setTransitions(ui.transitions);},[renderMotion,ui.performance,ui.transitions]);
  useEffect(()=>{const renderer=waveRenderer716.current;if(!renderer)return;
    if(wantedVisual716||visualIntent716!==null||!waveRunning){renderer.setPlaying(wantedVisual716);return;}
    // Avoid flashing the idle green state during a transient skip/pause snapshot.
    const timer=setTimeout(()=>renderer.setPlaying(false),160);return()=>clearTimeout(timer);
  },[wantedVisual716,visualIntent716,waveRunning]);
  // Retain the optional timeline-based rhythm setting. No microphone or PCM tap.
  const signalRef=useRef({uri:'',timeline:null,running:false,playing:false,enabled:false});
  const wakeRing=useRef(()=>{});
  const signals=signalRef.current;
  signals.running=waveRunning;signals.playing=playing;signals.enabled=ui.bass&&!ui.performance;
  useEffect(()=>{
    const uri=now.uri;signals.uri=uri;signals.timeline=null;
    if(!renderMotion||!wantedVisual716||!signals.enabled||!MW_URI.test(uri)||typeof Spicetify.getAudioData!=='function')return;
    let alive=true;const cache=audioCache.current;const entry=cache.get(uri);
    if(entry&&(entry.value||Date.now()-entry.at<60000)){signals.timeline=entry.value;wakeRing.current();return;}
    Promise.resolve().then(()=>Spicetify.getAudioData(uri)).then(mwAudioTimeline).catch(()=>null).then(value=>{if(!alive)return;cache.set(uri,{value,at:Date.now()});if(cache.size>12)cache.delete(cache.keys().next().value);signals.timeline=value;wakeRing.current();});
    return()=>{alive=false;};
  },[now.uri,renderMotion,wantedVisual716,ui.bass,ui.performance]);
  useEffect(()=>{
    const renderer=waveRenderer716.current;if(!renderer||!renderMotion)return;
    if(window.matchMedia?.('(prefers-reduced-motion: reduce)').matches)return;
    let frame=0,last=0,source='';let smooth={...ringEnvelope7318.current};
    const sourceUpdate=v=>{if(v!==source){source=v;setVisualSource(old=>old===v?old:v);}};
    const tick=ts=>{
      frame=0;const dt=last?Math.min(.10,(ts-last)/1000):.033;last=ts;
      const s=signalRef.current;let target={pulse:0,level:0};
      if(s.enabled&&s.running&&s.playing&&s.uri){let seconds=0;try{seconds=(P.getProgress()||0)/1000;}catch(_){}target=mwRingSignal7318(s.timeline,seconds);sourceUpdate(s.timeline?'Ритм · анализ Spotify':'Свободное движение · нет аудиоданных');}
      else sourceUpdate('Пульсация приостановлена');
      smooth=mwVisualEnvelope078(smooth,target,dt);ringEnvelope7318.current=smooth;renderer.setSignal(smooth);
      if((s.enabled&&s.running&&s.playing&&s.timeline)||Math.abs(smooth.pulse-target.pulse)>.0005||Math.abs(smooth.level-target.level)>.0005)frame=requestAnimationFrame(tick);
    };
    const wake=()=>{if(!frame){last=0;frame=requestAnimationFrame(tick);}};wakeRing.current=wake;wake();return()=>{wakeRing.current=()=>{};cancelAnimationFrame(frame);};
  },[renderMotion]);
  useEffect(()=>wakeRing.current(),[waveRunning,playing,now.uri,ui.bass,ui.performance]);
