/* WebKit transport, same RPC contract as Android. No recommendation logic. */
(()=>{'use strict';
 const send=(kind,data={})=>window.webkit.messageHandlers.mywave.postMessage({kind,...data});
 window.MyWaveIOS=Object.freeze({
  identity:()=>window.__mwIOSIdentity||'',
  request:(id,op,raw)=>send('rpc',{id,op,raw}),
  notify:message=>send('notify',{message:String(message).slice(0,300)}),
  reload:()=>send('reload')
 });
})();
