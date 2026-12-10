const $=id=>document.getElementById(id);
let selection=[],busy=false;
const bridge=window.MyWaveAndroid;
let controller;
try {controller=createMobileController(nativeHost(bridge));controller.setPrefs({mode:'known',activity:'any',mood:'any',language:'any'});}catch(e){controller=null;}
$('demo-label').textContent='MyWave Android · Подбор из любимых треков';
$('status').textContent=controller?'Нажми Play, чтобы подобрать музыку из медиатеки.':'Spotify ещё не готов. Закрой и снова открой Мою волну.';
$('play').disabled=!controller;
$('play').setAttribute('aria-label','Подобрать музыку');
$('foot').textContent='Первый тест: до 200 любимых треков. ИИ, жанры, другие фильтры и бесконечная очередь пока не подключены.';
for(const id of ['day','day-title','genre-title','genres','ai','chat'])$(id).hidden=true;
$('settings').textContent='По характеру: Любимое. Остальные фильтры пока недоступны.';
$('tune').onclick=()=>{$('settings').hidden=!$('settings').hidden;$('tune').setAttribute('aria-expanded',String(!$('settings').hidden));};
const start=document.createElement('button');start.className='pill play';start.textContent='Запустить подборку';start.hidden=true;$('tracks').after(start);
function element(tag,text){const e=document.createElement(tag);e.textContent=text;return e;}
function yieldFrame(){return new Promise(r=>setTimeout(r,60));}
$('play').onclick=async()=>{if(busy||!controller)return;busy=true;selection=[];start.hidden=true;$('tracks').replaceChildren();$('status').textContent='Подбираем музыку…';await yieldFrame();try{const items=await controller.preview({kind:'personal',count:6});selection=(items||[]).map(x=>x.track.uri);for(const [i,x] of (items||[]).entries()){const li=element('li',''),info=element('div','');info.append(element('strong',x.track.name),element('small',x.track.artists.map(a=>a.name).join(', ')));li.append(element('span',String(i+1)),info);$('tracks').append(li);}start.hidden=!selection.length;$('status').textContent=selection.length?'Подборка готова':'Нет подходящих любимых треков';}catch(e){$('status').textContent='Не удалось прочитать медиатеку. Проверь Spotify и повтори.';}finally{busy=false;}};
start.onclick=async()=>{if(busy||!selection.length)return;busy=true;start.disabled=true;$('status').textContent='Запускаем подборку…';await yieldFrame();try{const result=bridge.playSelection(bridge.accountId(),JSON.stringify(selection));$('status').textContent=result==='OK'?'Подборка запущена':String(result);}catch(e){$('status').textContent='Spotify не подтвердил запуск. Проверь плеер.';}finally{busy=false;start.disabled=false;}};
