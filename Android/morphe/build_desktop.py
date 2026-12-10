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
    pres=pres.replace(a,a+"h('div',{className:'mw-mobile-hero-main'+(settings?' mw-mobile-tune-open':''),...window.__mwHeroGestureProps(()=>!busy&&!!now.uri,dir=>Promise.resolve(dir<0?P.next():P.back()).catch(e=>notifyLocal085('Spotify не выполнил действие: '+e.message)))},",1)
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
    pre=s[start:profile_end] # original profile exits because mobile adapter already defines it
    core=s[profile_end:end]
    assert core.startswith('// MyWave AI') and 'function mwBoot070' in core
    out=pre+'\n'+core+'\n'+s[shortcut:usage_end]+'\n'+pref+'\n'+pres+'''\nconst mwMiniDraft090=new Map();
const root=Spicetify.ReactDOM.createRoot(document.getElementById('mywave-root'));
root.render(Spicetify.React.createElement(MyWaveGate070));
})();
'''
    assert s[engine:end] in out
    return out
if __name__=='__main__':
    print(build(),end='')
