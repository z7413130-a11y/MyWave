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
    pref=s[prefs_start:app_start]
    a=pref.index(' const path='); b=pref.index(' function element(',a)
    pref=pref[:a]+''' const isPrefs=()=>!document.getElementById('mywave-preferences').hidden;
 function target(){return {parent:document.getElementById('mywave-preferences'),fallback:true};}
'''+pref[b:]
    pref=pref.replace("toggle('localBass','Локальный анализ басов Windows','Windows local bass analyzer');note('Локальный анализ работает только с запущенным помощником Windows.','Local bass analysis requires the Windows helper.');", "toggle('localBass','Реакция на басы Android','Android bass reaction');note('Анализ звука устройства только на открытой странице волны. Android может запросить разрешение на микрофон для Visualizer; микрофон не записывается. При недоступности используется анализ ритма Spotify.','Device output analysis only while the wave page is visible. Android may request microphone permission for Visualizer; no microphone recording. Spotify rhythm analysis is used when unavailable.');action(actions(),'Разрешить анализ басов','Allow bass analysis',()=>window.MyWaveAndroid.requestBassPermission());")
    pref=pref.replace("if(!write(k,input.checked))input.checked=!!read()[k];","if(!write(k,input.checked))input.checked=!!read()[k];else if(k==='localBass'&&input.checked)window.MyWaveAndroid.requestBassPermission();")
    a=pref.index("  group('Обновления MyWave'"); b=pref.index('return root;',a)
    pref=pref[:a]+"  group('Версия MyWave','MyWave version');row('Android','Android').append(element('span','0.7.4 / 0.9.3 AI Beta','mw-prefs-version726'));"+pref[b:]
    pres=s[app_start:s.index('\nconst css090=',app_start)]
    # Remove the whole desktop-only header action group (settings and fullscreen).
    a=pres.index(",h('div',{className:'mw-top-actions070'},topButton724(")
    b=pres.index("\n    h('section',{className:'mw-hero ",a)
    assert pres[a:b].endswith(')),')
    pres=pres[:a]+'),'+pres[b:]
    pres=pres.replace('const [full,setFull]=useState(false);const rootRef=useRef(null);','const full=false;const rootRef=useRef(null);')
    a=pres.index('  useEffect(()=>{if(!full)return;'); b=pres.index('\n',pres.index('  useEffect(()=>{if(!full&&document.fullscreenElement',a))
    pres=pres[:a]+pres[b:]
    # Group only the title, subtitle and controls in a stage of exactly the orb height.
    a="h('div',{className:'mw-center mw-center733'},"
    assert pres.count(a)==1
    pres=pres.replace(a,a+"h('div',{className:'mw-mobile-hero-main'+(settings?' mw-mobile-tune-open':'')},",1)
    b="        notices085.toasts.length?"
    assert pres.count(b)==1
    pres=pres.replace(b,"        ),\n"+b,1)
    pres=pres.replace('MY WAVE  /  AI BETA 0.9.3','MY WAVE  /  ANDROID 0.7.4')
    # Only mobile gate presentation changes; account-scoped engine remains untouched.
    old_gate="h('main',{className:'mw-root'},h('p',{className:'mw-status'},slow?'Не удалось определить аккаунт. Проверь подключение к Spotify.':'Загрузка профиля Spotify…'))"
    new_gate="h('main',{className:'mw-root mw-mobile-account'},h('h1',null,'Моя волна'),h('p',{role:'status'},slow?'Ожидаем активную сессию Spotify. Проверь вход в аккаунт и подключение.':'Подключение к Spotify…'),slow?h('button',{type:'button',onClick:()=>window.__mwRetryAccount()},'Повторить'):null)"
    assert old_gate in pres
    pres=pres.replace(old_gate,new_gate,1)
    # Remove the Windows-only helper control, retain every music filter.
    old="h('label',{className:'mw-bass-option'},h('input',{type:'checkbox',checked:bassLocal,tabIndex:settings?0:-1,onChange:e=>setBassLocal(e.target.checked)}),' Реакция на басы (локальный помощник Windows)'),"
    assert old in pres
    pres=pres.replace(old,'').replace("const bassLocal=ui.localBass,setBassLocal=v=>setUI('localBass',v);",'const bassLocal=ui.localBass;')
    # Native bass samples are delivered as scalar FFT-derived values, never raw audio.
    a=pres.index('    function connect(){',pres.index('let alive=true, frame=0, last=0'))
    b=pres.index('    function tick(ts){',a)
    pres=pres[:a]+"""    let nativeBeat=0;
    if(bassLocal)window.MyWaveAndroid.bassLease(true);
"""+pres[b:]
    pres=pres.replace('      if(bassLocal&&retryAt&&ts>=retryAt){retryAt=0;connect();}', '''      if(bassLocal&&ts-nativeBeat>800){nativeBeat=ts;window.MyWaveAndroid.bassLease(!document.hidden);}
      if(bassLocal){const v=window.__mwAndroidBass;if(v&&performance.now()-v.at<350){bass=v.level;bassAt=v.at;}else bassAt=-Infinity;}''')
    pres=pres.replace('Басы · локальный звук Windows','Басы · звук Android').replace('Локальный звук недоступен · свободное движение','Анализ басов Android недоступен · свободное движение')
    pres=pres.replace('alive=false;cancelAnimationFrame(frame);if(socket){socket.onclose=socket.onmessage=socket.onerror=null;try{socket.close();}catch(_){}}','alive=false;cancelAnimationFrame(frame);if(bassLocal)window.MyWaveAndroid.bassLease(false);')
    # Keep React state and chart intact; touch gesture only changes existing page state.
    a=" const [page,setPage]=R.useState(0),[period,setPeriod]=R.useState('7')"
    assert a in pres
    b=pres.index('\n',pres.index(a))
    pres=pres[:b]+"""
 const touch=R.useRef(null),suppress=R.useRef(0);
 const startSwipe=e=>{if(e.touches.length!==1){touch.current=null;return;}const t=e.touches[0],chart=e.target.closest?.('.mw-stats-chart-scroll712');touch.current={x:t.clientX,y:t.clientY,id:t.identifier,at:Date.now(),chart};};
 const endSwipe=e=>{const a=touch.current;touch.current=null;if(!a)return;const t=Array.from(e.changedTouches).find(x=>x.identifier===a.id);if(!t)return;const d=window.__mwStatsSwipe(a,t,Date.now());if(d){suppress.current=Date.now()+350;setPage(v=>Math.max(0,Math.min(3,v+d)));}};
"""+pres[b:]
    a="className:'mw-feature070 mw-stats712','aria-label':tr('Музыкальная статистика','Listening statistics')"
    assert a in pres
    pres=pres.replace(a,a+",onTouchStart:startSwipe,onTouchEnd:endSwipe,onTouchCancel:()=>{touch.current=null;},onClickCapture:e=>{if(Date.now()<suppress.current){e.preventDefault();e.stopPropagation();}}",1)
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
