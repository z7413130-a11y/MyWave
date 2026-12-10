import assert from 'node:assert/strict';
import vm from 'node:vm';
import fs from 'node:fs';
const messages=[]; const window={__mwIOSIdentity:'session',webkit:{messageHandlers:{mywave:{postMessage:x=>messages.push(JSON.parse(JSON.stringify(x)))}}}};
vm.runInNewContext(fs.readFileSync(new URL('./ios-transport.js',import.meta.url),'utf8'),{window});
assert.equal(window.MyWaveIOS.identity(),'session');
window.MyWaveIOS.request('1','state','{}');window.MyWaveIOS.notify('hello');window.MyWaveIOS.reload();
assert.deepEqual(messages,[{kind:'rpc',id:'1',op:'state',raw:'{}'},{kind:'notify',message:'hello'},{kind:'reload'}]);
window.__mwIOSIdentity='';assert.equal(window.MyWaveIOS.identity(),'');console.log('PASS: WebKit RPC envelope, notification, reload, identity');
