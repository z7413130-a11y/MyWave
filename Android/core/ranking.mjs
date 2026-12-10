/* MyWave Android 0.1.0 — portable ranking core, extracted from desktop 0.9.3.
 * No Spotify network access or playback actions here. Host must supply account-scoped storage.
 */
export function createCore(mwStorage) {
 if (!mwStorage || typeof mwStorage.getItem !== 'function' || typeof mwStorage.setItem !== 'function') throw new TypeError('Account-scoped storage required');
 let aiRun080 = null;
  // Desktop extension.js lines 64–80
const MW_URI = /^spotify:track:[A-Za-z0-9]{22}$/;
const MW_MOOD = {energy:['workout','dance','edm','phonk','energetic','бодр','трениров','танцев'],happy:['happy','feel good','funk','disco','весел','весёл','позитив'],calm:['chill','ambient','acoustic','relax','спокой','релакс'],sad:['sad','melancholy','груст','печаль'],focus:['focus','lofi','lo-fi','study','instrumental','концентрац','учеб']};
const MW_ACTIVITY = {wake:['morning','wake up','good morning','утро'],road:['road trip','driving','road','в дорогу','за рул'],work:['focus','study','work','lofi','работ','концентрац'],sport:['workout','gym','running','спорт','трениров'],rest:['chill','relax','ambient','отдых','релакс']};
const MW_LANG = {ru:['russian','русск','российск'],foreign:['english','international','foreign','зарубеж','англоязыч'],instrumental:['instrumental','no vocals','piano solo','без слов','инструментал']};
const MW_QUERIES = {energy:['workout','dance hits','phonk'],happy:['feel good pop','happy hits','funk disco'],calm:['chill mix','acoustic chill','ambient'],sad:['sad songs','melancholy','sad indie'],focus:['deep focus','lofi beats','instrumental focus'],wake:['good morning','morning pop'],road:['road trip','driving music'],work:['focus music','lofi study'],sport:['workout hits','gym motivation'],rest:['chill mix','relaxing music']};
const mwUnit=v=>Number.isFinite(v)&&v>=0&&v<=1?v:null;
function mwNormalize(raw) {
  const t=raw?.track?.data || raw?.track || raw?.item?.item?.data || raw?.item?.data?.track || raw?.item?.data || raw?.item || raw?.data?.track || raw?.data || raw;
  if(!t || t.is_playable===false || t.isPlayable===false || t.playability?.playable===false) return null;
  const uri=t.uri || t._uri || raw?.track?._uri || raw?.track?.uri || raw?.item?.item?._uri || raw?.item?.item?.uri || raw?.item?._uri || raw?.item?.uri || raw?._uri || raw?.uri || (typeof t.id==='string'?'spotify:track:'+t.id:'');
  if(!MW_URI.test(uri))return null;
  const artists=t.artists?.items || t.artists || t.artist || [];
  const aa=(Array.isArray(artists)?artists:[artists]).map(a=>({name:typeof a==='string'?a:(a?.name||a?.profile?.name||''),id:a?.id||a?.uri?.split(':').pop()||''})).filter(a=>a.name);
  const title=t.name||t.title||t.metadata?.title||'';
  if(!aa.length && t.metadata?.artist_name)aa.push({name:t.metadata.artist_name});
  return {uri,name:title,artists:aa,album:typeof t.album==='string'?t.album:(t.album?.name||t.albumOfTrack?.name||''),popularity:Number.isFinite(t.popularity)?t.popularity:null, genres:Array.isArray(t.genres)?t.genres.filter(x=>typeof x==='string'):[],language:typeof t.language==='string'?t.language:'',instrumentalness:mwUnit(t.instrumentalness),energy:mwUnit(t.energy),valence:mwUnit(t.valence),danceability:mwUnit(t.danceability),tempo:Number.isFinite(t.tempo)&&t.tempo>0?t.tempo:null,instrumental:t.instrumental===true||t.isInstrumental===true,hasVocal:t.hasVocal===true};
}

  // Desktop extension.js lines 82–87
const MW_MEMORY='my-wave-learning-v3';
function mwMemory(){try{const m=JSON.parse(mwStorage.getItem(MW_MEMORY)||'{}');return {tracks:m.tracks||{},artists:m.artists||{},recent:Array.isArray(m.recent)?m.recent:[],hours:m.hours||{}};}catch(_){return {tracks:{},artists:{},recent:[],hours:{}};}}
function mwSave(m){try{mwStorage.setItem(MW_MEMORY,JSON.stringify(m));}catch(_){}}
function mwLearn(t,event,seconds=0){if(!MW_URI.test(t?.uri||''))return;const m=mwMemory(), now=Date.now(), hour=Math.floor(new Date().getHours()/6);const delta={like:5,unlike:-3,ban:-10,skip:-1.5,finish:2,listen:.45,manual:1.5}[event]||0;const clamp=(x,a,b)=>Math.max(a,Math.min(b,x));const prev=m.tracks[t.uri]||{score:0,plays:0,seconds:0};prev.score=clamp((prev.score||0)+delta,-20,25);prev.seconds=(prev.seconds||0)+seconds;prev.at=now;prev.name=t.title||t.name||prev.name||'';prev.artist=t.artist||prev.artist||'';if(['finish','listen','skip'].includes(event)){prev.plays=(prev.plays||0)+1;m.recent=[t.uri,...m.recent.filter(x=>x!==t.uri)].slice(0,200);}if(event==='ban')prev.banned=true;m.tracks[t.uri]=prev;
 const names=(t.artist||'').split(',').map(a=>a.trim().toLowerCase()).filter(Boolean);for(const a of names){const v=m.artists[a]||{score:0,at:0};m.artists[a]={score:clamp(v.score*.997+delta*.65,-16,30),at:now};if(delta>0&&['finish','listen','manual'].includes(event)){const h=m.hours[hour]||(m.hours[hour]={});h[a]=clamp((h[a]||0)+delta*.3,0,10);if(Object.keys(h).length>100)delete h[Object.keys(h)[0]];}}
 for(const [k,v] of Object.entries(m.tracks).sort((a,b)=>(b[1].at||0)-(a[1].at||0)).slice(2000))if(!v.banned)delete m.tracks[k];for(const [k] of Object.entries(m.artists).sort((a,b)=>b[1].at-a[1].at).slice(500))delete m.artists[k];mwSave(m);}

  // Desktop extension.js lines 144–158
const norm=s=>String(s||'').toLowerCase().trim();
const artistNames=t=>(t.artists||[]).map(a=>norm(a.name)).filter(Boolean);
const uniq=a=>[...new Set(a.filter(Boolean))];
const artistKey=t=>artistNames(t)[0]||t.uri;
// Personal discovery only: saved-library membership and recent recommendation identity.
const DISCOVERY_RECENT_KEY='my-wave-discovery-recent-v1';
const discoveryRecent=new Map();let savedUris=new Set(),savedIdentities=new Set();
function songIdentity(t){const a=artistKey(t);let title=norm(t.name||t.title).normalize('NFKC').replace(/\s*[-–—]\s*(?:\d{4}\s+)?remaster(?:ed)?(?:\s+\d{4})?\s*$/i,'').replace(/\s*[([](?:\d{4}\s+)?remaster(?:ed)?(?:\s+\d{4})?[)\]]\s*$/i,'').replace(/\s+/g,' ').trim();return title&&a&&a!==t.uri?title+'|'+a:'';}
function trimDiscovery(){const cutoff=Date.now()-12*3600000;for(const [k,v] of discoveryRecent)if(v<cutoff)discoveryRecent.delete(k);while(discoveryRecent.size>240)discoveryRecent.delete(discoveryRecent.keys().next().value);}
try{const stored=JSON.parse(mwStorage.getItem(DISCOVERY_RECENT_KEY)||'[]');if(Array.isArray(stored))for(const e of stored)if(Array.isArray(e)&&typeof e[0]==='string'&&Number.isFinite(e[1]))discoveryRecent.set(e[0],e[1]);trimDiscovery();}catch(_){}
function rememberDiscovery(t){if(!MW_URI.test(t?.uri||''))return;const id=songIdentity(t);for(const k of [t.uri,id&&'song:'+id].filter(Boolean)){discoveryRecent.delete(k);discoveryRecent.set(k,Date.now());}}
function saveDiscovery(){trimDiscovery();try{mwStorage.setItem(DISCOVERY_RECENT_KEY,JSON.stringify([...discoveryRecent]));}catch(_){}}
function isRecentDiscovery(t){const id=songIdentity(t);return discoveryRecent.has(t.uri)||!!id&&discoveryRecent.has('song:'+id);}
function markSaved(items){for(const x of items){const t=mwNormalize(x);if(!t)continue;savedUris.add(t.uri);const id=songIdentity(t);if(id)savedIdentities.add(id);}}
function isSavedDiscovery(t){const id=songIdentity(t);return savedUris.has(t.uri)||!!id&&savedIdentities.has(id);}

  // Desktop extension.js lines 203–203
function merge(items){const m=new Map();for(const x of items){const t=mwNormalize(x.track);if(!t)continue;const prev=m.get(t.uri);if(!prev)m.set(t.uri,{...x,track:t,labels:uniq([x.label,...(x.labels||[])]),contextLabels:uniq([...(x.contextLabels||[]),...(['catalog-playlist','personal-playlist'].includes(x.source)?[x.label]:[])])});else{prev.known||=x.known;prev.saved||=x.saved;prev.catalog||=x.catalog;prev.affinity=Math.max(prev.affinity||0,x.affinity||0);prev.labels=uniq([...prev.labels,x.label,...(x.labels||[])]);prev.contextLabels=uniq([...prev.contextLabels,...(x.contextLabels||[]),...(['catalog-playlist','personal-playlist'].includes(x.source)?[x.label]:[])]);prev.track.genres=uniq([...prev.track.genres,...t.genres]);if(!prev.track.artists.length)prev.track.artists=t.artists;if(!prev.track.name)prev.track.name=t.name;if(prev.track.popularity===null)prev.track.popularity=t.popularity;if(!prev.track.language)prev.track.language=t.language;for(const k of ['instrumentalness','energy','valence','danceability','tempo'])if(prev.track[k]===null)prev.track[k]=t[k];prev.track.instrumental||=t.instrumental;prev.track.hasVocal||=t.hasVocal;}}return [...m.values()];}

  // Desktop extension.js lines 207–231
function mwLanguage073(value){const lang=norm(value).replace(/_/g,'-');if(/^(ru|rus|russian)(-|$)/.test(lang))return 'ru';if(!/^[a-z]{2,3}(?:-[a-z0-9]{2,8})*$/.test(lang)||/^(und|unk|zxx|mul|mis|xx|zz|na|non|un)(-|$)/.test(lang))return '';return 'foreign';}
function mwStrict073(t,language){if(language==='any')return true;const lang=mwLanguage073(t.language);if(language==='instrumental')return !t.hasVocal&&!lang&&(Number.isFinite(t.instrumentalness)?t.instrumentalness>=.90:t.instrumental===true);if(language==='ru'||language==='foreign')return !t.instrumental&&lang===language;return false;}
// 0.7.3.1: confirmed evidence first, narrow catalog context second.
// Search query labels are deliberately NOT used here.
const mwInstrumentalTag731=/(?:\binstrumentals?\b|\bno (?:vocals|lyrics)\b|\bvocal[- ]free\b|\bsolo piano\b|\bpiano solo\b|\bpeaceful piano\b|\bclassical piano\b|\bpiano in the background\b|\bsolo guitar\b|\bsolo cello\b|без (?:слов|вокала)|инструментальн|инструментал(?:$|\s))/iu;
const mwVocalTag731=/(?:\bwith vocals\b|\bvocal (?:version|mix|music)\b|\binstrumentals? and vocals?\b|\bvocals? and instrumentals?\b|\b(?:feat\.?|featuring|ft\.)\s|\bkaraoke\b|\b(?:not|non)[ -]instrumental\b|с вокалом|с текстом)/iu;
const mwRussianTag731=/(?:\brussian (?:songs|pop|rap|rock|hip[- ]hop|hits|music|dance|party)\b|русск(?:ие|ая|ий|ую|их|оязычн)|на русском|рус(?:ский|ская|ские) поп)/iu;
const mwForeignTag731=/(?:\b(?:english|spanish|french|german|italian|korean|japanese|portuguese) (?:songs|pop|rap|rock|hits|music)\b|англоязычн|на английском|испанские песни|французские песни)/iu;
function mwLanguageTier731(x,language){
 const t=x.track;if(language==='any')return 2;
 if(language==='instrumental'&&(t.hasVocal||mwVocalTag731.test(t.name||'')))return 0;
 if(mwStrict073(t,language))return 2;
 const lang=mwLanguage073(t.language),name=t.name||'', album=t.album||'', context=[...(x.contextLabels||[]),...(t.genres||[])];
 const meta=[name,album,...context];
 if(language==='instrumental'){
  if(t.hasVocal||lang||Number.isFinite(t.instrumentalness)&&t.instrumentalness<.5||mwVocalTag731.test(name))return 0;
  return meta.some(v=>mwInstrumentalTag731.test(v)&&!mwVocalTag731.test(v))?1:0;
 }
 if(lang||t.instrumental||Number.isFinite(t.instrumentalness)&&t.instrumentalness>=.9||meta.some(v=>mwInstrumentalTag731.test(v)))return 0;
 const cyr=/[А-Яа-яЁё]/u.test(name),latin=/[a-z]/i.test(name);
 const cyrContext=/[А-Яа-яЁё]/u.test([name,album,...(t.artists||[]).map(a=>a.name)].join(' '));
 if(language==='ru')return context.some(v=>mwRussianTag731.test(v))&&(cyrContext||context.some(v=>/на русском|русскоязычн/i.test(v)))?1:0;
 if(language==='foreign')return !cyr&&latin&&context.some(v=>mwForeignTag731.test(v))?1:0;
 return 0;
}

  // Desktop extension.js lines 248–249
function mwActivityMatch073(t,key,kind){const e=t.energy,v=t.valence,d=t.danceability,b=t.tempo;if(kind==='mood'){switch(key){case 'energy':return e===null?null:e>=.65;case 'happy':return v===null?null:v>=.65;case 'calm':return e===null?null:e<=.4;case 'sad':return v===null?null:v<=.35;case 'focus':return e===null||t.instrumentalness===null?null:e<=.6&&t.instrumentalness>=.6;}}else{switch(key){case 'wake':return e===null||v===null?null:e>=.35&&v>=.45;case 'road':return e===null||d===null?null:e>=.45&&d>=.4;case 'work':return e===null?null:e<=.6;case 'sport':return e===null||b===null?null:e>=.7&&b>=105;case 'rest':return e===null?null:e<=.4;}}return null;}
function mwPopularity732(x){const t=x.track;if(Number.isFinite(t.popularity))return {score:t.popularity*.75-(t.popularity<60?28:0),approx:t.popularity<60};const chart=(x.contextLabels||[]).some(v=>/\b(?:top\s*(?:50|100|hits)|viral\s*50|charts?|(?:today.s|biggest) hits|popular hits)\b|топ\s*[-–]?\s*(?:50|100)|популярн|хиты|чарт/i.test(v));return {score:chart?42:0,approx:true};}

  // Desktop extension.js lines 252–274
function rank(items,p,kind,blocked,count=5){const m=mwMemory(), recent=new Set(m.recent.slice(0,40)), veryRecent=new Set(m.recent.slice(0,8)), hidden=new Set(p.hidden||[]), tastes=new Map();const list=merge(items);if(kind==='personal')trimDiscovery();for(const x of list)if(x.known)for(const a of artistNames(x.track))tastes.set(a,(tastes.get(a)||0)+(x.saved?2:1));const hour=Math.floor(new Date().getHours()/6);let ranked=[];
 for(const x of list){const t=x.track,mem=m.tracks[t.uri];if(blocked.has(t.uri)||hidden.has(t.uri)||mem?.banned||veryRecent.has(t.uri))continue;if(kind==='style'&&!(x.affinity>0))continue;const known=!!(x.known||mem?.plays||mem?.score>0||kind==='personal'&&isSavedDiscovery(t));if(kind==='personal'&&['mix','discover'].includes(p.mode)&&isRecentDiscovery(t))continue;const tags=[...t.genres,...x.labels].join(' ').toLowerCase();const hit=terms=>!!terms?.some(a=>tags.includes(a));const a=artistNames(t);const taste=Math.max(0,...a.map(k=>Math.min(16,Math.log2(1+(tastes.get(k)||0))*3)))+Math.max(-12,...a.map(k=>Math.max(-12,Math.min(12,(m.artists[k]?.score||0)*.55+(p.feedback?.[k]||0)*.25+(m.hours[hour]?.[k]||0)*.2))));let score=taste+Math.max(-12,Math.min(12,mem?.score||0))+(x.saved?4:0)-(recent.has(t.uri)?25:0)+(Math.random()-.5)*3;let notes=[];
 if(kind==='style'){score=score*.45+x.affinity;}
 else {const languageTier=mwLanguageTier731(x,p.language);if(!languageTier)continue;if(p.language!=='any'){score+=languageTier===2?130:20;if(languageTier===1)notes.push('language');}score+=(x.affinity||0)*.35+(x.source==='radio'?12:x.source==='top'?8:x.source==='recent'?4:0);if(!known&&x.catalog)score+=9;
 const evidence=[...t.genres,...(x.contextLabels||[])].join(' ').toLowerCase();for(const [k,dict,weight] of [['mood',MW_MOOD,42],['activity',MW_ACTIVITY,36]])if(p[k]!=='any'){const actual=mwActivityMatch073(t,p[k],k);if(actual===true)score+=weight;else if(actual===false){score-=weight;notes.push(k);}else if(dict[p[k]]?.some(term=>evidence.includes(term)))score+=weight*.65;else{score-=weight*.35;notes.push(k);}}
 if(p.mode==='known'){if(!known)continue;score+=(x.saved||isSavedDiscovery(t)?28:0)+Math.max(0,mem?.score||0);}if(p.mode==='discover'&&(known||m.recent.includes(t.uri)))continue;if(p.mode==='popular'){const popularity=mwPopularity732(x);score+=popularity.score;if(popularity.approx)notes.push('mode');}}
 if(kind==='personal'&&p.aiPlan){const plan=p.aiPlan;const actual=norm([t.name,t.album,...t.genres,...t.artists.map(a=>a.name)].join(' '));const context=norm((x.contextLabels||[]).join(' '));const matches=(term,value)=>{const a=norm(term);return a.length>1&&value.includes(a);};if(plan.avoid.some(term=>matches(term,actual)||matches(term,context)))continue;score+=plan.prefer.reduce((n,term)=>n+(matches(term,actual)?16:matches(term,context)?8:0),0);}
 ranked.push({...x,known,score,notes});}
 // Character is independent of mood/language. In discovery never fall back to
 // known items; in personal mode use only verified catalog discoveries as anchors.
 if(kind==='personal'){
  if(p.mode==='known'||p.mode==='popular')ranked=ranked.filter(x=>p.mode==='popular'||x.known);
  else {
   let novel=ranked.filter(x=>!x.known);const familiar=ranked.filter(x=>x.known);
   if(!novel.length&&p.mode==='discover')return [];
   if(p.mode==='discover'||p.mode==='popular')ranked=novel;
   else {const cap=p.aiPlan&&aiRun080?.explicit?Math.max(1,count-novel.length):p.language!=='any'?Math.max(1,count-novel.length):count>=5&&novel.length>=count-1?1:0;
    familiar.sort((a,b)=>b.score-a.score);ranked=[...novel,...familiar.slice(0,cap)];}
  }
 }
 if(kind==='personal'){const exact=ranked.filter(x=>!x.notes.length);if(exact.length>=count)ranked=exact;}
 const fresh=ranked.filter(x=>!recent.has(x.track.uri));if(fresh.length>=count)ranked=fresh;
 const result=[],counts=new Map(),identities=new Set();while(ranked.length&&result.length<count){const wantKnown=kind==='personal'&&p.mode==='mix'&&result.length===count-1;const value=x=>x.score-(counts.get(artistKey(x.track))||0)*17+(kind==='personal'&&p.mode==='mix'&&x.known===wantKnown?9:0);ranked.sort((a,b)=>value(b)-value(a));let ix=0;if(kind==='personal'&&['mix','discover'].includes(p.mode)){const preferred=ranked.findIndex(x=>x.known===wantKnown);if(preferred>=0)ix=preferred;}const x=ranked.splice(ix,1)[0];const identity=kind==='personal'?songIdentity(x.track):'';if(identity&&identities.has(identity))continue;if(identity)identities.add(identity);result.push(x);const k=artistKey(x.track);counts.set(k,(counts.get(k)||0)+1);}return result;}

  // Desktop extension.js lines 332–336
function mwTrackTitle7319(v){return norm(v).normalize('NFKC').replace(/\s*\([^)]*(?:remaster|remix|sped up|slowed|live|version|edit|акустич|ремикс)[^)]*\)\s*$/iu,'').replace(/\s*[-–—]\s*(?:.*\b(?:remaster|remix|sped up|slowed|live|version|edit)\b.*)$/iu,'').replace(/\s+/g,' ').trim();}
function mwSameArtist7319(a,b){return (a.artists||[]).some(x=>(b.artists||[]).some(y=>x.id&&y.id?x.id===y.id:norm(x.name)&&norm(x.name)===norm(y.name)));}
function mwAudioDistance7319(a,b){let sum=0,weight=0,n=0;for(const [k,w] of [['energy',2],['valence',1.2],['danceability',1.2],['instrumentalness',1.5],['tempo',1]]){const x=a[k],y=b[k];if(!Number.isFinite(x)||!Number.isFinite(y))continue;let d=Math.abs(x-y);if(k==='tempo'){if(x<=0||y<=0)continue;d=Math.min(Math.abs(Math.log2(x/y)),Math.abs(Math.log2(x/y)-1),Math.abs(Math.log2(x/y)+1));d=Math.min(1,d*3);}sum+=d*w;weight+=w;n++;}return n>=3?sum/weight:null;}
function mwTrackScore7319(x,a,policy=null){const t=x.track;if(!a||t.uri===a.uri)return null;const same=mwSameArtist7319(t,a),title=mwTrackTitle7319(t.name),base=mwTrackTitle7319(a.name);if(same&&title&&title===base)return null;const d=mwAudioDistance7319(a,t);const direct=x.affinity>=100;const genre=(a.genres||[]).some(k=>(t.genres||[]).some(v=>norm(k)===norm(v)));const sameAlbum=same&&a.album&&norm(t.album)===norm(a.album);if(d!==null&&d>.48)return null;if(!direct&&d!==null&&d>(policy?.maxDistance??.32))return null;if(policy&&direct&&d!==null&&d>Math.min(.48,policy.maxDistance+.12))return null;if(!direct&&x.affinity<80&&!same&&!genre&&d===null)return null;if(!direct&&x.affinity<80&&d===null&&!sameAlbum&&!genre&&x.affinity<70)return null;return (x.affinity||0)*(direct?(policy?.radioWeight??1):1)+(d===null?0:(policy?.audioWeight??30)*(1-d))+ (sameAlbum?5:0)+(genre?7:0);}
function mwRankTrack7319(items,p,a,blocked,count,policy=null,plan=null){const m=mwMemory(),hidden=new Set(p.hidden||[]),recent=new Set(m.recent.slice(0,8));const ranked=merge(items).flatMap(x=>{const t=x.track;if(blocked.has(t.uri)||hidden.has(t.uri)||m.tracks[t.uri]?.banned||recent.has(t.uri))return [];let score=mwTrackScore7319(x,a,policy);if(score===null)return [];let notes=x.affinity<100&&mwAudioDistance7319(a,t)===null?['сходство треков']:[];if(plan){const f=p,known=!!(x.known||m.tracks[t.uri]?.plays||isSavedDiscovery(t));if(f.mode==='known'&&!known||f.mode==='discover'&&known)return [];const tier=mwLanguageTier731(x,f.language);if(!tier)return [];if(f.language!=='any'&&tier===1)notes.push('language');const evidence=norm([t.name,t.album,...t.genres,...t.artists.map(a=>a.name)].join(' '));const context=norm((x.contextLabels||[]).join(' '));if(plan.avoid.some(v=>evidence.includes(norm(v))||context.includes(norm(v))))return [];score+=plan.prefer.reduce((n,v)=>n+(evidence.includes(norm(v))?8:0),0);for(const k of ['mood','activity'])if(f[k]!=='any'){const match=mwActivityMatch073(t,f[k],k);if(match===false)score-=20;else if(match===true)score+=20;if(match!==true)notes.push(k);}if(f.mode==='popular'){const pop=mwPopularity732(x);score+=pop.score;if(pop.approx)notes.push('mode');}}return [{...x,score,notes}];});const result=[],artists=new Map(),titles=new Set();while(ranked.length&&result.length<count){const value=x=>x.score-(artists.get(artistKey(x.track))||0)*(policy?.artistPenalty??9);ranked.sort((a,b)=>value(b)-value(a));const x=ranked.shift(),id=songIdentity(x.track);if(id&&titles.has(id))continue;if(id)titles.add(id);result.push(x);const k=artistKey(x.track);artists.set(k,(artists.get(k)||0)+1);}return result;}

  // Desktop extension.js lines 580–582
function mwAISeedIdentity084(t){return {title:String(t?.name||'').trim().slice(0,120),artist:String(t?.artists?.[0]?.name||'').trim().slice(0,120)};}
function mwAISeedKey084(t){return JSON.stringify([String(t?.title||'').normalize('NFKC').trim().toLowerCase(),String(t?.artist||'').normalize('NFKC').trim().toLowerCase()]);}
function mwAISeedOrder084(suggestions,shortlist){const keys=new Map();for(const x of shortlist){const k=mwAISeedKey084(mwAISeedIdentity084(x.track));if(!keys.has(k))keys.set(k,[]);keys.get(k).push(x.track.uri);}const order=new Map();for(const v of suggestions||[]){const matches=keys.get(mwAISeedKey084(v));if(matches?.length===1&&!order.has(matches[0]))order.set(matches[0],order.size);}return order;}

 return Object.freeze({normalize:mwNormalize, merge, rank, rankTrack:mwRankTrack7319, learn:mwLearn, memory:mwMemory, markSaved, rememberDiscovery, saveDiscovery, languageTier:mwLanguageTier731, audioDistance:mwAudioDistance7319, aiSeedOrder:mwAISeedOrder084, setAiContext(value){aiRun080=value?{explicit:!!value.explicit}:null;}});
}
