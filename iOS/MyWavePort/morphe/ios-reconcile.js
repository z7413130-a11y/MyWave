/* Native commands are acknowledged only by a fresh host snapshot. No algorithm changes. */
async function command(op,args={}){
  if(!window.__myWaveProfile070.ready)throw Error('Spotify account unavailable');
  const identity=router, confirm=['add','remove','play'].includes(op);
  if(!confirm){await rpc(op,args);await poll();return;}
  await pollInFlight;
  if(!await poll()||router!==identity)throw Error('Spotify state unavailable');
  const before=state, items=args.items||[];
  if((op==='add'||op==='remove')&&!before.queueVisible)throw Error('Spotify queue unavailable');
  const oldKeys=new Set((before.next||[]).map(x=>JSON.stringify([x.uri,x.uid])));
  const key=x=>JSON.stringify([x.uri,x.uid]);
  await rpc(op,args);
  for(let i=0;i<20;i++){
    if(!window.__myWaveProfile070.ready||router!==identity)throw Error('Spotify account changed');
    await pollInFlight;
    if(await poll()&&window.__myWaveProfile070.ready&&router===identity){
      if(op==='play'&&state.data?.item?.uri===args.uri&&state.playing)return;
      if(state.queueVisible&&op==='add'){
        const newEntries=(state.next||[]).filter(x=>x.uid&&x.provider==='queue'&&!oldKeys.has(key(x)));
        const counts=new Map();for(const x of newEntries)counts.set(x.uri,(counts.get(x.uri)||0)+1);
        if(items.every(x=>{const n=counts.get(x.uri)||0;counts.set(x.uri,n-1);return n>0;}))return;
      }
      if(state.queueVisible&&op==='remove'&&items.every(x=>!(state.next||[]).some(y=>key(y)===key(x))))return;
    }
    if(i<19)await new Promise(r=>setTimeout(r,200));
  }
  throw Error('Spotify не подтвердил операцию '+op+'; повтор не отправлен');
}
