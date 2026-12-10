import {createCore} from './ranking.mjs';
// Proposed host contract, NOT an upstream Morphe API. Native integration is not yet implemented.
export const requiredMethods = Object.freeze(['accountId','getItem','setItem','getCandidates','currentTrack','queueSnapshot','startOwnedWave','appendOwnedTracks','stopOwnedWave','subscribePlayback']);
export function capabilities(host) {
 const missing=requiredMethods.filter(k=>typeof host?.[k]!=='function');
 return {ready:missing.length===0,missing};
}
// Deliberately only ranks: never starts playback or mutates Spotify's queue until the bridge is verified.
export function connectRanking(host) {
 const c=capabilities(host);
 if(!c.ready)throw new Error('Native bridge incomplete: '+c.missing.join(', '));
 const account=host.accountId();
 if(typeof account!=='string'||!account.trim())throw new Error('No verified account');
 const check=()=>{if(host.accountId()!==account)throw new Error('Account changed; reconnect required');};
 const storage={getItem(k){check();return host.getItem(account,k);},setItem(k,v){check();host.setItem(account,k,v);}};
 const core=createCore(storage);
 return Object.freeze({async preview({kind='personal',seed=null,prefs={},count=6,blocked=[]}={}){
  check();const candidates=await host.getCandidates({kind,seed,prefs});check();
  if(!Array.isArray(candidates))throw new Error('Invalid candidate response');
  const p={mode:'mix',mood:'any',activity:'any',language:'any',...prefs};
  const anchor=kind==='track'?core.normalize(seed):null;
  if(kind==='track'&&!anchor)throw new Error('Invalid seed track');
  const result=kind==='track'?core.rankTrack(candidates,p,anchor,new Set(blocked),count):core.rank(candidates,p,kind==='personal'?'personal':'style',new Set(blocked),count);
  return result;
 },core});
}
