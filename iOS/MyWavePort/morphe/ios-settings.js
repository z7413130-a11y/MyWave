/* iOS settings UI delegates every value to the original Android preferences API. */
(()=>{'use strict';
 const fields=[['coverColors','Цвет под обложку','Cover colors'],['bass','Реакция на ритм','Rhythm animation'],['transitions','Плавные переходы','Transitions'],['showGenres','Жанры','Genres'],['showArtists','Исполнители','Artists'],['showStats','Статистика','Statistics'],['cardMotion','Анимация карточек','Card animation'],['performance','Режим производительности','Performance mode']];
 const el=(tag,txt)=>{const x=document.createElement(tag);if(txt)x.textContent=txt;return x;};
 let panel=null,timer=null;
 const offlineKey='mywave:ios:offline-ui';
 const offlineDefaults={coverColors:true,bass:true,transitions:true,showGenres:true,showArtists:true,showStats:true,cardMotion:true,performance:false,locale:'ru'};
 const offlineRead=()=>{try{return {...offlineDefaults,...JSON.parse(localStorage.getItem(offlineKey)||'{}')};}catch(_){return {...offlineDefaults};}};
 const offlineSettings=()=>{
  const ui=offlineRead(); panel=el('section');panel.className='mw-ios-prefs';document.body.append(panel);
  const close=el('button','Готово');close.onclick=()=>window.__mwIOSSettings();panel.append(close,el('h2','MyWave'),el('p','Локальные настройки предпросмотра. Плеер, рекомендации и настройки аккаунта пока недоступны.'));
  const save=()=>{try{localStorage.setItem(offlineKey,JSON.stringify(ui));window.dispatchEvent(new Event('mywave-ui-changed726'));}catch(_){window.MyWaveIOS.notify('Не удалось сохранить настройки.');}};
  for(const [k,ru,eng] of fields){const label=el('label',ui.locale==='en'?eng:ru),x=el('input');x.type='checkbox';x.checked=!!ui[k];x.onchange=()=>{ui[k]=x.checked;save();};label.append(x);panel.append(label);}
  const label=el('label','Язык / Language'),select=el('select');for(const [v,t] of [['ru','Русский'],['en','English']]){const opt=el('option',t);opt.value=v;select.append(opt);}select.value=ui.locale;select.onchange=()=>{ui.locale=select.value;save();};label.append(select);panel.append(label);
 };
 window.__mwIOSSettings=()=>{
  if(panel){clearInterval(timer);window.__mwNativePreferences?.cancel();panel.remove();panel=null;return;}
  const api=window.__mwNativePreferences,s=api?.snapshot();if(!s?.ready){offlineSettings();return;}
  const en=s.ui.locale==='en',tr=(a,b)=>en?b:a;const account=s.account;
  panel=el('section');panel.className='mw-ios-prefs';document.body.append(panel);
  const close=el('button',tr('Готово','Done'));close.onclick=()=>window.__mwIOSSettings();panel.append(close,el('h2','MyWave'));
  const add=(name,control)=>{const l=el('label',name);l.append(control);panel.append(l);return control;};
  const report=el('p');const show=r=>{report.textContent=r?.error||r?.message||'';};
  for(const [k,ru,eng] of fields){const x=el('input');x.type='checkbox';x.checked=!!s.ui[k];add(tr(ru,eng),x);x.onchange=()=>show(api.set(account,k,x.checked));}
  const select=(pairs,value)=>{const x=el('select');for(const [v,t] of pairs){const o=el('option',t);o.value=v;x.append(o);}x.value=value;return x;};
  const lang=add(tr('Язык','Language'),select([['ru','Русский'],['en','English']],s.ui.locale));lang.onchange=()=>{show(api.set(account,'locale',lang.value));window.__mwIOSSettings();window.__mwIOSSettings();};
  panel.append(el('h3',tr('Искусственный интеллект','AI')));
  const enabled=el('input');enabled.type='checkbox';enabled.checked=!!s.config.enabled;add(tr('Включить ИИ','Enable AI'),enabled);
  const provider=add(tr('Поставщик','Provider'),select(['openai','deepseek','gemini','groq','openrouter','local','custom'].map(x=>[x,x]),s.config.provider));
  const input=(name,value,type='text')=>{const x=el('input');x.type=type;x.value=value||'';return add(name,x);};
  const model=input(tr('Модель','Model'),s.config.model),endpoint=input('API URL',s.config.endpoint),key=input('API key','','password');key.autocomplete='off';key.placeholder=s.hasKey?tr('Ключ сохранён','Key saved'):'';
  const fallback=el('input');fallback.type='checkbox';fallback.checked=!!s.config.fallback;add(tr('Обычный поиск при ошибке','Fallback search'),fallback);
  const cfg=()=>({enabled:enabled.checked,provider:provider.value,model:model.value,endpoint:endpoint.value,fallback:fallback.checked});
  const button=(name,fn)=>{const b=el('button',name);b.onclick=fn;panel.append(b);};
  button(tr('Сохранить','Save'),()=>{const r=api.save(account,cfg(),key.value,false);show(r);if(r.ok)key.value='';});
  button(tr('Проверить API','Test API'),()=>{show(api.test(account,cfg(),key.value));key.value='';});
  button(tr('Удалить ключ','Clear key'),()=>{show(api.save(account,cfg(),'',true));key.value='';key.placeholder='';});
  panel.append(report,el('p',tr('Используйте доверенный HTTPS API. Ключ ИИ хранится в локальном хранилище WebKit, как в исходном Android-модуле.','Use a trusted HTTPS API. The AI key uses the original WebKit local storage design.')));
  timer=setInterval(()=>{const n=api.snapshot();if(n.account!==account){window.__mwIOSSettings();return;}if(n.testing)show(n);},1000);
 };
})();
