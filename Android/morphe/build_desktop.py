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
    pref=pref.replace("toggle('localBass','Локальный анализ басов Windows','Windows local bass analyzer');note('Локальный анализ работает только с запущенным помощником Windows.','Local bass analysis requires the Windows helper.');",'')
    a=pref.index("  group('Обновления MyWave'"); b=pref.index('return root;',a)
    pref=pref[:a]+"  group('Версия MyWave','MyWave version');row('Android','Android').append(element('span','0.7.1 / 0.9.3 AI Beta','mw-prefs-version726'));"+pref[b:]
    pres=s[app_start:s.index('\nconst css090=',app_start)]
    needle="h('div',{className:'mw-top-actions070'},topButton724("
    assert needle in pres
    pres=pres.replace(needle,"h('div',{className:'mw-top-actions070'},h('button',{type:'button',className:'mw-icon mw-mobile-gear',onClick:()=>window.__mwSettings(true),'aria-label':ui.locale==='en'?'Settings':'Настройки'},'⚙'),topButton724(",1)
    pres=pres.replace('MY WAVE  /  AI BETA 0.9.3','MY WAVE  /  ANDROID 0.7.1')
    # Only mobile gate presentation changes; account-scoped engine remains untouched.
    old_gate="h('main',{className:'mw-root'},h('p',{className:'mw-status'},slow?'Не удалось определить аккаунт. Проверь подключение к Spotify.':'Загрузка профиля Spotify…'))"
    new_gate="h('main',{className:'mw-root mw-mobile-account'},h('h1',null,'Моя волна'),h('p',{role:'status'},slow?'Ожидаем активную сессию Spotify. Проверь вход в аккаунт и подключение.':'Подключение к Spotify…'),slow?h('button',{type:'button',onClick:()=>window.__mwRetryAccount()},'Повторить'):null)"
    assert old_gate in pres
    pres=pres.replace(old_gate,new_gate,1)
    # Remove the Windows-only helper control, retain every music filter.
    old="h('label',{className:'mw-bass-option'},h('input',{type:'checkbox',checked:bassLocal,tabIndex:settings?0:-1,onChange:e=>setBassLocal(e.target.checked)}),' Реакция на басы (локальный помощник Windows)'),"
    assert old in pres
    pres=pres.replace(old,'').replace("const bassLocal=ui.localBass,setBassLocal=v=>setUI('localBass',v);",'const bassLocal=false;')
    # On a phone expand inside the native page, not over Spotify navigation.
    pres=pres.replace('rootRef.current?.requestFullscreen?.()','undefined')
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
