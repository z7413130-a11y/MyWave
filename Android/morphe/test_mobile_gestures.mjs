import assert from 'node:assert/strict';
import vm from 'node:vm';
import fs from 'node:fs';
const ctx=vm.createContext({performance:{now:()=>1000}});ctx.window=ctx;vm.runInContext(fs.readFileSync(new URL('./mobile-gestures.js',import.meta.url),'utf8'),ctx);
const calls=[],el={setPointerCapture(){}},props=ctx.__mwHeroGestureProps(()=>true,d=>calls.push(d));
function event(x,y,extra={}){return {currentTarget:el,pointerType:'touch',pointerId:1,isPrimary:true,clientX:x,clientY:y,...extra};}
const wait=()=>new Promise(r=>setImmediate(r));
function drag(x,y,x2,y2){props.onPointerDown(event(x,y));props.onPointerMove(event((x+x2)/2,(y+y2)/2));props.onPointerUp(event(x2,y2));}
drag(250,80,40,90);await wait();assert.deepEqual(calls,[-1]);let prevented=false;props.onClickCapture({currentTarget:el,preventDefault(){prevented=true},stopPropagation(){}});assert.equal(prevented,true);
drag(40,100,250,105);await wait();assert.deepEqual(calls,[-1,1]);
drag(100,50,110,220);await wait();assert.equal(calls.length,2);
drag(100,50,106,52);await wait();assert.equal(calls.length,2);
props.onPointerDown(event(100,100));props.onPointerCancel(event(40,100));props.onPointerUp(event(40,100));await wait();assert.equal(calls.length,2);
const css=fs.readFileSync(new URL('./mobile.css',import.meta.url),'utf8');assert.match(css,/\.mw-mobile-stats-lane\{[^}]*overflow-x:auto[^}]*scroll-snap-type:x mandatory/);assert.match(css,/\.mw-mobile-stats-lane \.mw-stats-chart-scroll712\{overflow:visible!important/);assert.match(css,/\.mw-mobile-hero-main\{touch-action:pan-y/);
console.log('PASS: left/right, vertical drag and tap untouched, cancel, suppressed click, scroll lane CSS');
