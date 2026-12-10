"""Derive mobile presentation from the supplied, unmodified 0.9.3 desktop sources."""
from pathlib import Path
import re,sys
BASE=Path(__file__).resolve().parents[1]

def build():
    s=(BASE/'desktop-093/extension.js').read_text()
    start=s.index('function mwUiLanguage070')
    profile_end=s.index('// MyWave AI 0.8.0:')
    engine=s.index('(function mwBoot070(){')
    shortcut=s.index('(function mwUsage070(){')
    # Remove the desktop sidebar IIFE by locating the engine's exact end.
    end=s.index('\n})();',s.index('function init(){if(!window.Spicetify?.Player?.addEventListener)',engine))+len('\n})();')
    usage_end=s.index('(function mwUpdates070(){')
    prefs_start=s.index('(function mwSpotifyPreferences726(){')
    app_start=s.index('; (function myWaveSharedPresentation090(){') if '; (function myWaveSharedPresentation090(){' in s else s.index('; (function myWaveSharedPresentation090(){'.replace('; ',';'))
    # Settings are native Android views; only the account-scoped transport is JS.
    pref=(BASE/'morphe/native-preferences.js').read_text()
    pres=s[app_start:s.index('\nconst css090=',app_start)]
    # Remove the whole desktop-only header action group (settings and fullscreen).
    a=pres.index(",h('div',{className:'mw-top-actions070'},topButton724(")
    b=pres.index("\n    h('section',{className:'mw-hero ",a)
    assert pres[a:b].endswith(')),')
    pres=pres[:pres.index("    h('header',{className:'mw-head'}")]+pres[b:]
    pres=pres.replace('const [full,setFull]=useState(false);const rootRef=useRef(null);','const full=false;const rootRef=useRef(null);')
    a=pres.index('  useEffect(()=>{if(!full)return;'); b=pres.index('\n',pres.index('  useEffect(()=>{if(!full&&document.fullscreenElement',a))
    pres=pres[:a]+pres[b:]
    # Group only the title, subtitle and controls in a stage of exactly the orb height.
    a="h('div',{className:'mw-center mw-center733'},"
    assert pres.count(a)==1
    pres=pres.replace(a,a+"h('div',{className:'mw-mobile-hero-main'+(settings?' mw-mobile-tune-open':''),...window.__mwHeroGestureProps(()=>!busy&&!!now.uri,dir=>window.__mwSwipeTrack713(dir).catch(e=>notifyLocal085('Spotify не выполнил действие: '+e.message)))},",1)
    b="        notices085.toasts.length?"
    assert pres.count(b)==1
    pres=pres.replace(b,"        ),\n"+b,1)

    # Only mobile gate presentation changes; account-scoped engine remains untouched.
    old_gate="h('main',{className:'mw-root'},h('p',{className:'mw-status'},slow?'Не удалось определить аккаунт. Проверь подключение к Spotify.':'Загрузка профиля Spotify…'))"
    new_gate="h('main',{className:'mw-root mw-mobile-account'},h('h1',null,'Моя волна'),h('p',{role:'status'},slow?'Ожидаем активную сессию Spotify. Проверь вход в аккаунт и подключение.':'Подключение к Spotify…'),slow?h('button',{type:'button',onClick:()=>window.__mwRetryAccount()},'Повторить'):null)"
    assert old_gate in pres
    pres=pres.replace(old_gate,new_gate,1)
    # Remove the Windows-only helper control, retain every music filter.
    old="h('label',{className:'mw-bass-option'},h('input',{type:'checkbox',checked:bassLocal,tabIndex:settings?0:-1,onChange:e=>setBassLocal(e.target.checked)}),' Реакция на басы (локальный помощник Windows)'),"
    assert old in pres
    pres=pres.replace(old,'').replace("const bassLocal=ui.localBass,setBassLocal=v=>setUI('localBass',v);",'const bassLocal=ui.localBass;')
    # Remove the local bass source and its entire connection/lease path. Retain the
    # independent beat/loudness timeline option (not low-frequency analysis).
    pres=pres.replace('const bassLocal=ui.localBass;','').replace('localBass:false,','')
    a=pres.index('    function connect(){',pres.index('let alive=true, frame=0, last=0'))
    b=pres.index('    function tick(ts){',a)
    pres=pres[:a]+pres[b:]
    pres=pres.replace('      if(bassLocal&&retryAt&&ts>=retryAt){retryAt=0;connect();}','')
    pres=pres.replace('      const live=bassLocal&&ts-bassAt<350;','')
    pres=pres.replace('mwRingSignal7318(timeline,seconds,live?bass:null)','mwRingSignal7318(timeline,seconds,null)')
    pres=pres.replace("live?'Басы · локальный звук Windows':timeline?'Ритм · анализ Spotify':bassLocal?'Локальный звук недоступен · свободное движение':'Свободное движение · нет аудиоданных'", "timeline?'Ритм · анализ Spotify':'Свободное движение · нет аудиоданных'")
    pres=pres.replace('alive=false;cancelAnimationFrame(frame);if(socket){socket.onclose=socket.onmessage=socket.onerror=null;try{socket.close();}catch(_){}}','alive=false;cancelAnimationFrame(frame);')
    pres=pres.replace(',bassLocal,ui.bass',',ui.bass')
    pres=pres.replace(', socket=null, retry=0, retryAt=0, bass=0, bassAt=-Infinity','')
    a=pres.index('  if(Number.isFinite(liveBass)){')
    b=pres.index('  if(level!==null)',a)
    pres=pres[:a]+pres[b:]
    pres=pres.replace('mwRingSignal7318(timeline,t,liveBass=null)','mwRingSignal7318(timeline,t)').replace('mwRingSignal7318(timeline,seconds,null)','mwRingSignal7318(timeline,seconds)')
    # The chart must not own a competing horizontal scroller on mobile.
    pres=pres.replace('minmax(${series.length>10?14:28}px,1fr)','minmax(0,1fr)')
    # Bottom shade follows the current viewport and never intercepts touches.
    pres=pres.replace('const full=false;const rootRef=useRef(null);','const full=false;const rootRef=useRef(null);\n  useEffect(()=>window.__mwAttachShade(rootRef.current),[]);')
    # Keep all four statistics pages mounted in a real, finger-driven native scroll lane.
    a=" const [page,setPage]=R.useState(0),[period,setPeriod]=R.useState('7')"
    assert a in pres
    b=pres.index('\n',pres.index(a))
    pres=pres[:b]+"""
 const statsLane=R.useRef(null);
 const moveStats=i=>{const el=statsLane.current;if(!el)return;const child=el.children[Math.max(0,Math.min(3,i))];if(child)el.scrollTo({left:child.offsetLeft-el.children[0].offsetLeft,behavior:window.matchMedia?.('(prefers-reduced-motion: reduce)').matches?'auto':'smooth'});};
 const syncStats=e=>{const el=e.currentTarget,base=el.children[0]?.offsetLeft||0;let best=0,dist=Infinity;Array.from(el.children).forEach((child,i)=>{const d=Math.abs(child.offsetLeft-base-el.scrollLeft);if(d<dist){best=i;dist=d;}});setPage(best);};
"""+pres[b:]
    a=pres.index(' let panel;\n if(page===0)')
    b=pres.index("\n return h('section',{className:'mw-feature070 mw-stats712'",a)
    panels=pres[a:b].replace(' let panel;\n if(page===0)',' const panels=[0,1,2,3].map(index=>{let panel;\n if(index===0)').replace('else if(page===1)','else if(index===1)').replace('else if(page===2)','else if(index===2)')
    pres=pres[:a]+panels+'\n return panel;});'+pres[b:]
    a="()=>setPage(v=>Math.max(0,v-1))";b="()=>setPage(v=>Math.min(3,v+1))"
    assert a in pres and b in pres
    pres=pres.replace(a,'()=>moveStats(page-1)',1).replace(b,'()=>moveStats(page+1)',1)
    old="h('div',{className:'mw-stats-panel712',key:page},panel)"
    new="h('div',{className:'mw-mobile-stats-lane',ref:statsLane,onScroll:syncStats,tabIndex:0},...panels.map((panel,i)=>h('div',{className:'mw-mobile-stats-slide',key:i,'aria-label':names[i]},h('div',{className:'mw-stats-panel712'},panel))))"
    assert pres.count(old)==1
    pres=pres.replace(old,new,1)
    # Smooth a continuously rendered ring. Do not rotate or resize it in response to bass.
    pres=pres.replace('smooth=mwRingEnvelope7318(smooth,target,dt);',"smooth={pulse:smooth.pulse+(target.pulse-smooth.pulse)*(1-Math.exp(-dt/(target.pulse>smooth.pulse?.085:.30))),level:smooth.level+(target.level-smooth.level)*(1-Math.exp(-dt/(target.level>smooth.level?.18:.65)))};")
    pres=pres.replace('if(ts-last<31)return; // ~30 updates/s, no React re-render per frame','if(ts-last<15)return; // frame-synchronized interpolation, no React re-render per frame')
    pres=pres.replace("orb.style.setProperty('--mw-bend',(pulse*Math.sin(seconds*2.7)*7).toFixed(2)+'deg');","orb.style.setProperty('--mw-bend','0deg');")
    pres=pres.replace('if(jump)smooth.pulse=0;','// A seek changes the target, not the current envelope.')
    pres=pres.replace("orb.style.setProperty('--mw-ring-thickness7318',(energy*4+pulse*3).toFixed(2)+'%');",'')
    # 0.7.8: remove unused desktop-only presentation paths, retain the original core.
    pres=pres.replace('function MyWaveGate070({mini=false}={})','function MyWaveGate070()').replace('id,mini}):','id}):')
    pres=pres.replace('function MyWaveApp({mini=false}={})','function MyWaveApp()').replace('const full=false;const rootRef=useRef(null);','const rootRef=useRef(null);')
    pres=pres.replace("+(mini?' mw-mini090':'')+(full?' mw-full070':'')",'')
    a=pres.index("    mini&&now.title?"); b=pres.index("    !full&&h('div',{className:'mw-extras070'}",a)
    pres=pres[:a]+pres[b:];pres=pres.replace("    !full&&h('div',{className:'mw-extras070'}","    h('div',{className:'mw-extras070'}",1)
    a=pres.index('  const btn = (type,label');b=pres.index('  const activeWave=',a);pres=pres[:a]+pres[b:]
    a=pres.index('  const filterList733=');b=pres.index("  return h('main',{ref:rootRef",a);pres=pres[:a]+pres[b:]
    a=pres.index('function mwRingEnvelope7318(');b=pres.index('// Cover palette:',a);pres=pres[:a]+pres[b:]
    pres=pres.replace('mwMiniDraft090','mwMobileDraft078')
    pres=pres.replace('intensity:70,blur:60,','').replace("autoUpdates:false,repo:'',",'').replace(",autoUpdates:false,repo:''",'')
    pres=pres.replace("function mwUiRead070(){return {...MW_UI_DEFAULT070,...mwRead070('my-wave-ui-070',{})};}","function mwUiRead070(){const saved=mwRead070('my-wave-ui-070',{});return Object.fromEntries(Object.entries(MW_UI_DEFAULT070).map(([k,v])=>[k,saved?.[k]??v]));}")
    pres=pres.replace(",style:{'--mw-intensity070':ui.intensity/70,'--mw-blur070':ui.blur/60}",'')
    pres=pres.replace("  const setUI=(k,v)=>setUi(old=>{const n={...old,[k]:v};mwWrite070('my-wave-ui-070',n);return n;});\n",'')
    pres=pres.replace("  const active = useRef(true);\n",'').replace("  useEffect(() => {active.current = true; return () => {active.current = false;};}, []);\n",'')
    # Avoid reading/parsing the account's stored preferences on every React render.
    pres=pres.replace('const init = useRef(read()).current;','const initRef=useRef(null);if(initRef.current===null)initRef.current=read();const init=initRef.current;')
    # Store fixed visual defaults in CSS; old slider values no longer affect Android.
    # Keep visual animation and palette state separate from playback/queue state.
    a=pres.index('  useEffect(()=>{if(!ui.coverColors)');b=pres.index('  const modes =',a)
    pres=pres[:a]+(BASE/'morphe/visual-hooks.js').read_text()+'\n'+pres[b:]
    pres=pres.replace('  const [wavePalette,setWavePalette]=useState(MW_DEFAULT_PALETTE);','')
    # The Android stage owns fixed color banks; React no longer updates inherited gradient colors.
    old=",style:Object.fromEntries(wavePalette.map((color,i)=>['--mw-cover-'+i,color]))"
    assert pres.count(old)==1
    pres=pres.replace(old,'',1)
    old="h('div',{className:'mw-orb-stage','aria-hidden':true},h('div',{ref:orbRef,className:'mw-orb'+(!ui.bass?' mw-ring-static7318':'')},...Array.from({length:6},(_,i)=>h('i',{key:i,className:'mw-cloud-'+i}))))"
    new="h('div',{className:'mw-orb-stage','aria-hidden':true},h('span',{className:'mw-palette-glow079'}),h('div',{ref:orbRef,className:'mw-orb'+(!ui.bass?' mw-ring-static7318':'')},h('span',{className:'mw-palette-core079'}),...Array.from({length:6},(_,i)=>h('i',{key:i,className:'mw-cloud-'+i},h('span',{className:'mw-palette-cloud079'})))))"
    assert pres.count(old)==1
    pres=pres.replace(old,new,1)

    pres=pres.replace("  const motionRate=useRef(null);\n  const ringEnvelope7318=useRef({pulse:0,level:0});\n  const audioCache=useRef(new Map());", "  const motionRate=useRef(null);\n  const ringEnvelope7318=useRef({pulse:0,level:0});\n  const audioCache=useRef(new Map());")
    # Keep the existing cover extractor for other cards. Wave requests retain the last
    # good palette instead of substituting default colors during a transient failure.
    pres=pres.replace('function mwLoadCoverPalette(src,onPalette) {','function mwLoadCoverPalette(src,onPalette,keepOnFailure=false) {')
    pres=pres.replace('if(!src){onPalette(MW_DEFAULT_PALETTE);return ()=>{};}','if(!src){if(!keepOnFailure)onPalette(MW_DEFAULT_PALETTE);return ()=>{};}')
    pres=pres.replace('onPalette(palette||MW_DEFAULT_PALETTE);','if(palette||!keepOnFailure)onPalette(palette||MW_DEFAULT_PALETTE);')
    # Snapshot polling stays at the same cadence while the page is visible, but
    # unchanged snapshots are not re-rendered; session polling has one stable timer.
    pres=pres.replace("const timer=setInterval(()=>setUsage(window.__myWaveUsage070?.snapshot()||{}),3000);return()=>clearInterval(timer);","return mwVisibleSnapshot078(()=>window.__myWaveUsage070?.snapshot()||{},setUsage,3000);")
    pres=pres.replace("const timer=setInterval(()=>setDetail(window.__myWaveDetails712?.snapshot()||{}),3000);return()=>clearInterval(timer);","return mwVisibleSnapshot078(()=>window.__myWaveDetails712?.snapshot()||{},setDetail,3000);")
    a=pres.index('  useEffect(()=>{const timer=setInterval(()=>{setBusy(');b=pres.index('\n',a)
    pres=pres[:a]+"  useEffect(()=>{const update=()=>{setBusy(!!session.initialBusy);setBatch(session.batch);setPlayMode(session.playMode||'personal');setStyleTitle(session.styleTitle||'');setWaveRunning(session.running);if(session.backgroundMessage===session.message)setMessage(session.message);};update();const timer=setInterval(update,350);return()=>clearInterval(timer);},[session]);"+pres[b:]
    # No repeated DOM measurements for each scroll event. Layout is measured only
    # when the lane size changes; current page is updated only when it actually changes.
    a=pres.index(' const syncStats=e=>');b=pres.index('\n',a)
    pres=pres[:a]+" const statsPage=R.useRef(0);const syncStats=e=>{const el=e.currentTarget,step=el.clientWidth+12;if(step<=0)return;const best=Math.max(0,Math.min(3,Math.round(el.scrollLeft/step)));if(best!==statsPage.current){statsPage.current=best;setPage(best);}};"+pres[b:]
    pres=pres.replace("className:'mw-hero '+(waveRunning?", "className:'mw-hero '+((aiVisible083||notices085.toasts.length)&&!settings?'mw-mobile-feedback078 ':'')+(waveRunning?")
    pres=pres.replace('if(window.__myWaveMini090)return;', 'if(window.__mwAndroidPresentation078)return;window.__mwAndroidPresentation078=true;')
    # 0.7.13: keep one mounted player layout; use the existing controls and actions.
    a=pres.index('function MyWaveApp()');pres=pres[:a]+(BASE/'morphe/now-playing.js').read_text()+'\n'+pres[a:]
    a=pres.index("        h('div',{className:'mw-hero-heading733'}")
    b=pres.index('        ),\n        ),',a)
    lines=pres[a:b].splitlines()
    assert len(lines)==6 and 'mw-hero-play733' in lines[3] and 'mw-context-pill' in lines[4] and 'mw-ai-toggle083' in lines[5]
    large,mode,ai=[line.strip().removesuffix(',') for line in lines[3:]]
    pres=pres[:a]+"        h(MyWaveNowPlaying712,{now,playing:waveIsPlaying733,running:waveRunning,busy,onToggle:toggleWave,onError:notifyLocal085,largePlay:"+large+",modeControl:"+mode+",aiControl:"+ai+"}),\n"+pres[b+len('        ),\n'):]
    pres=pres.replace("const n={uri:item.uri||'',title:","const n={uri:item.uri||'',uid:item.uid||'',title:",1)
    # Propagate native swipe errors so the outgoing card is restored immediately.
    pres=pres.replace(".catch(e=>notifyLocal085('Spotify не выполнил действие: '+e.message)))", ".catch(e=>{notifyLocal085('Spotify не выполнил действие: '+e.message);throw e;}))",1)
    # Keep the dormant desktop-only fallback profile implementation out of the bundle.
    pres=(BASE/'morphe/visual-runtime.js').read_text()+'\n'+pres
    pre=s[start:s.index('\n',start)] # only locale helper; the Android account bridge is the sole profile implementation
    core=s[profile_end:end]
    assert core.startswith('// MyWave AI') and 'function mwBoot070' in core
    out=pre+'\n'+core+'\n'+s[shortcut:usage_end]+'\n'+pref+'\n'+pres+'''\nconst mwMobileDraft078=new Map();
const root=Spicetify.ReactDOM.createRoot(document.getElementById('mywave-root'));
root.render(Spicetify.React.createElement(MyWaveGate070));
})();
'''
    assert s[engine:end] in out
    return out
def mobile_styles():
    # The entire tail of 0.9.3 style.css is scoped to the unused right sidebar.
    # Preserve every common rule and the original desktop source file.
    css=(BASE/'desktop-093/style.css').read_text()
    marker='/* 0.9.0 — MyWave Mini. All overrides are scoped to the native right panel. */'
    assert css.count(marker)==1
    common=css.split(marker,1)[0]
    # Drop only rules whose every selector requires a removed desktop component.
    # Mixed selectors and negated predicates remain untouched.
    unused=re.compile(r'\.(?:mw-full070|mw-full-footer070|mw-full-buttons070|mw-head|mw-head-wave-icon7313|mw-tag|mw-top-actions070|mw-top-encore724|mw-dialog070|mw-dialog-back070|mw-dialog-body072|mw-dialog-footer072)(?![\w-])')
    def remove_rule(match):
        selector=re.sub(r'/\*.*?\*/','',match.group(1),flags=re.S).strip()
        if selector.startswith('@') or ':not(' in selector or not selector:return match.group(0)
        return '' if all(unused.search(x) for x in selector.split(',')) else match.group(0)
    common=re.sub(r'([^{}]+)\{([^{}]*)\}',remove_rule,common)
    return common+'\n'+(BASE/'morphe/mobile.css').read_text()

if __name__=='__main__':
    print(build(),end='')
