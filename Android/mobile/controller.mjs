import {connectRanking} from '../core/host.mjs';
export const defaults=Object.freeze({mode:'mix',mood:'any',activity:'any',language:'any'});
const choices={mode:['mix','known','discover','popular'],mood:['any','energy','happy','calm','sad','focus'],activity:['any','wake','road','work','sport','rest'],language:['any','ru','foreign','instrumental']};
export function sanitizePrefs(value={}){return Object.fromEntries(Object.entries(defaults).map(([k,v])=>[k,choices[k].includes(value?.[k])?value[k]:v]));}
// Own adapter contract; not Morphe method names. Preview only until native ownership is verified.
export function createMobileController(host){
 const account=host.accountId(); const ranking=connectRanking(host); let generation=0;
 let prefs=sanitizePrefs();try{prefs=sanitizePrefs(JSON.parse(host.getItem(account,'mw-mobile-prefs-v1')||'{}'));}catch{}
 const check=()=>{if(host.accountId()!==account)throw Error('Account changed; reconnect required');};
 return Object.freeze({get prefs(){return {...prefs};},setPrefs(next){check();prefs=sanitizePrefs({...prefs,...next});generation++;host.setItem(account,'mw-mobile-prefs-v1',JSON.stringify(prefs));return {...prefs};},cancel(){generation++;},async preview(request={}){check();const id=++generation;const items=await ranking.preview({...request,prefs:{...prefs},count:Math.max(1,Math.min(12,Number(request.count)||6))});check();if(id!==generation)return null;return items;}});
}
