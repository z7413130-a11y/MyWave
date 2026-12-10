import {requiredMethods} from '../core/host.mjs';
// Synthetic data, never sent to Spotify. No live playback methods are implemented.
export function demoHost(storage){
 const account='local-demo'; const data=Array.from({length:24},(_,i)=>({track:{uri:'spotify:track:'+String(i+1).padStart(22,'0'),name:['Северный свет','Тихий город','Ночной маршрут','Пульс','Линия горизонта','Отражение'][i%6]+' '+(1+Math.floor(i/6)),artists:[{name:'Демо-исполнитель '+(i%8+1)}],genres:[['electronic','hip hop','indie','ambient'][i%4]],energy:(i%10)/10,valence:((i+3)%10)/10,danceability:.6,tempo:90+i*3,language:i%2?'ru':'en',popularity:40+i*2},affinity:100+i,catalog:true,known:i%5===0}));
 const no=()=>{throw Error('Live playback is not connected');};
 return {accountId:()=>account,getItem:(a,k)=>storage.getItem('mw-demo:'+a+':'+k),setItem:(a,k,v)=>storage.setItem('mw-demo:'+a+':'+k,v),getCandidates:async({kind,seed})=>data.filter(x=>kind!=='genre'||x.track.genres.includes(seed?.label)),currentTrack:()=>null,queueSnapshot:()=>[],startOwnedWave:no,appendOwnedTracks:no,stopOwnedWave:no,subscribePlayback:()=>()=>{}};
}
