/* Native settings transport. The unchanged desktop AI API remains the sole credential/configuration owner. */
(()=>{'use strict';
 const K='my-wave-ui-070';
 const defaults={coverColors:true,bass:true,transitions:true,showGenres:true,showArtists:true,showStats:true,cardMotion:true,intensity:70,blur:60,performance:false,locale:'ru',autoUpdates:false,repo:''};
 const toggles=['coverColors','bass','transitions','showGenres','showArtists','showStats','cardMotion','performance'];
 const store=()=>window.__myWaveProfile070,ai=()=>window.__myWaveAI080;
 const read=()=>{try{const old=JSON.parse(store()?.getItem(K)||'{}');delete old.localBass;return {...defaults,...old};}catch(_){return {...defaults};}};
 const scope=()=>store()?.ready?String(store().id):'';
 let job=null, serial=0;
 function snapshot(){const account=scope();if(!account||!ai())return {ready:false};const ui=read(),config=ai().read();return {ready:true,account,ui,config,hasKey:ai().hasKey(config),testing:job?.account===account?job.state:'',message:job?.account===account?job.message:''};}
 function check(account){if(!account||account!==scope())throw Error('profile');}
 function result(account,fn){try{check(account);fn();return {ok:true,...snapshot()};}catch(e){return {ok:false,error:ai()?.error(e,read().locale==='en')||'Spotify profile not ready',...snapshot()};}}
 function set(account,key,value){return result(account,()=>{if(toggles.includes(key)){if(typeof value!=='boolean')throw Error('storage');}else if(['intensity','blur'].includes(key)){if(typeof value!=='number'||!Number.isFinite(value))throw Error('storage');value=Math.round(Math.max(0,Math.min(100,value)));}else if(key==='locale'){if(!['ru','en'].includes(value))throw Error('storage');}else throw Error('storage');const next=JSON.stringify({...read(),[key]:value});store().setItem(K,next);if(store().getItem(K)!==next)throw Error('storage');window.dispatchEvent(new Event('mywave-ui-changed726'));});}
 function save(account,config,key,clear){return result(account,()=>{if(job?.state==='running'&&job.account===account)throw Error('storage');ai().save(config,clear?'':(typeof key==='string'&&key.trim()?key.trim():undefined));job=null;});}
 function test(account,config,key){const r=save(account,config,key,false);if(!r.ok)return r;const id=++serial,controller=new AbortController();job={account,id,state:'running',message:'',controller};const en=read().locale==='en';Promise.resolve().then(()=>ai().test(ai().read(),controller.signal)).then(()=>{if(job?.id===id&&scope()===account){job.state='success';job.message=en?'Connected; search plan received.':'Подключение работает, план поиска получен.';}}).catch(e=>{if(job?.id===id&&scope()===account){job.state='error';job.message=ai().error(e,en);}});return {ok:true,...snapshot()};}
 function cancel(){if(job?.state==='running')job.controller.abort();job=null;serial++;}
 window.__mwNativePreferences={snapshot,set,save,test,cancel};
})();
