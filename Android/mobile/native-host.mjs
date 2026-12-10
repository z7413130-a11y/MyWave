// MyWave-owned read-only protocol, NOT an upstream Spicetify API.
// Real queue/playback remains disabled until verified native ownership is available.
export function nativeHost(bridge){
 for(const k of ['accountId','getItem','setItem','getCandidates'])if(typeof bridge?.[k]!=='function')throw Error('MyWave native bridge incomplete: '+k);
 const account=()=>{const a=bridge.accountId();if(typeof a!=='string'||!a.trim())throw Error('No verified account');return a;};
 const check=a=>{if(account()!==a)throw Error('Account changed; reconnect required');};
 const no=()=>{throw Error('Live playback is not connected');};
 return Object.freeze({accountId:account,getItem(a,k){check(a);const r=bridge.getItem(a,k);return r==null||r===''?null:String(r);},setItem(a,k,v){check(a);bridge.setItem(a,k,v);},async getCandidates(request){const a=account();const r=JSON.parse(bridge.getCandidates(a,JSON.stringify(request)));check(a);if(!Array.isArray(r)||r.length>1000)throw Error('Invalid candidate response');return r;},currentTrack:()=>null,queueSnapshot:()=>[],startOwnedWave:no,appendOwnedTracks:no,stopOwnedWave:no,subscribePlayback:()=>()=>{}});
}
