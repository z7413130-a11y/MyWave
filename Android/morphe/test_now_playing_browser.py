"""Generated CSS/gesture browser fixtures; not an Android device test."""
from pathlib import Path
from playwright.sync_api import sync_playwright
from build_desktop import build,mobile_styles
css=mobile_styles();js=build();here=Path(__file__).parent
assert 'h(MyWaveNowPlaying712,{now,playing:waveIsPlaying733' in js
assert 'P.setHeart(uri,!before)' in js and 'P.setPlaying(wanted)' in js
assert 'window.__mwTrackConfirmed712?.(el,dir)' in js
assert 'window.__mwSwipeTrack713(dir)' in js
assert "className:'mw-hero-subtitle733'" not in js
assert "className:'mw-track-title712'" not in js
fixture='''<div id="mywave-root"><main class="mw-root"><section class="mw-hero"><div class="mw-center mw-center733"><div class="mw-mobile-hero-main"><div class="mw-hero-actions733 mw-player713 mw-now-active713"><div class="mw-track-motion712"><div class="mw-hero-heading733 mw-player-heading713"><h2>Название трека</h2></div><div class="mw-player-stage713"><div class="mw-player-large713"><button class="mw-hero-play733">Play</button></div><div class="mw-player-cover713"><div class="mw-track-art712"></div></div><div class="mw-player-ai713"><button class="mw-ai-toggle083">AI</button></div></div></div><div class="mw-track-controls712 mw-player-row713"><button class="mw-track-round712 mw-player-small713">Ⅱ</button><div class="mw-player-mode713"><div class="mw-context-pill"><span class="mw-context-label">Играет в стиле «Очень длинное название музыкальной композиции»</span><button class="mw-context-close">×</button></div></div><button class="mw-track-round712 mw-player-save713">⊕</button></div></div></div></div></section><div style="height:700px"></div></main></div>'''
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox']);page=browser.new_page(viewport={'width':390,'height':720},is_mobile=True,has_touch=True)
    for w in (320,360,390,430):
        page.set_viewport_size({'width':w,'height':720});page.set_content('<meta name="viewport" content="width=device-width, initial-scale=1"><style>'+css+'</style>'+fixture)
        page.wait_for_timeout(600)
        art=page.locator('.mw-track-art712').bounding_box();row=page.locator('.mw-player-row713').bounding_box();mode=page.locator('.mw-player-mode713').bounding_box();small=page.locator('.mw-player-small713').bounding_box();save=page.locator('.mw-player-save713').bounding_box();ai=page.locator('.mw-ai-toggle083').bounding_box()
        assert abs(art['x']+art['width']/2-w/2)<2,(w,art)
        assert art['y']+art['height']<row['y'] and small['x']+small['width']<=mode['x']+1 and mode['x']+mode['width']<=save['x']+1,(w,art,row,mode,small,save)
        assert save['x']+save['width']<=w and ai['x']+ai['width']<=w,(w,ai,save)
        assert page.locator('.mw-player-small713').evaluate('e=>getComputedStyle(e).backgroundColor')=='rgb(30, 215, 96)'
        assert page.locator('.mw-player-save713').evaluate('e=>getComputedStyle(e).backgroundColor')==page.locator('.mw-context-pill').evaluate('e=>getComputedStyle(e).backgroundColor')
        assert page.locator('.mw-player-stage713').evaluate('e=>parseFloat(getComputedStyle(e).transitionDuration)')>=.30
        assert page.locator('.mw-context-label').evaluate('e=>e.scrollWidth<=e.clientWidth+1&&getComputedStyle(e).whiteSpace==="normal"')
        page.locator('.mw-player713').evaluate("e=>e.classList.remove('mw-now-active713')");page.wait_for_timeout(600)
        large=page.locator('.mw-hero-play733').bounding_box();assert abs(large['x']+large['width']/2-w/2)<2,(w,large)
        assert page.locator('.mw-player-cover713').evaluate('e=>+getComputedStyle(e).opacity')==0
        assert page.locator('.mw-player-large713').evaluate('e=>+getComputedStyle(e).opacity')==1
        assert page.locator('.mw-player-small713').evaluate('e=>getComputedStyle(e).visibility')=='hidden'
    page.set_content('<meta name="viewport" content="width=device-width, initial-scale=1"><style>'+css+'</style>'+fixture);page.add_script_tag(content=(here/'mobile-gestures.js').read_text());page.wait_for_timeout(350)
    page.evaluate('''() => {window.calls=[];window.rejectSwipe=false;const hero=document.querySelector('.mw-mobile-hero-main');const p=window.__mwHeroGestureProps(()=>true,d=>{calls.push(d);if(rejectSwipe)return Promise.reject(Error('denied'));});window.drag=(x,y,x2,y2,finish)=>{const e=(a,b)=>({currentTarget:hero,isPrimary:true,pointerType:'touch',pointerId:1,clientX:a,clientY:b});p.onPointerDown(e(x,y));p.onPointerMove(e(x2,y2));const style=hero.querySelector('.mw-track-motion712').style.transform;if(finish)p.onPointerUp(e(x2,y2));else p.onPointerCancel(e(x2,y2));return style;}}''')
    motion=page.locator('.mw-track-motion712')
    assert '-100px' in page.evaluate('drag(230,150,130,151,true)');page.wait_for_timeout(250);assert page.evaluate('calls')==[-1]
    assert motion.evaluate('e=>+getComputedStyle(e).opacity')==0 and motion.evaluate('e=>Math.abs(new DOMMatrix(getComputedStyle(e).transform).m41)>e.clientWidth')
    page.wait_for_timeout(750);assert motion.evaluate('e=>+getComputedStyle(e).opacity')==0, 'old artwork returned before native confirmation'
    page.evaluate("() => {const e=document.querySelector('.mw-track-motion712');e.querySelector('h2').textContent='Следующий трек';window.__mwTrackConfirmed712(e,-1);}");page.wait_for_timeout(320)
    assert motion.evaluate('e=>Math.abs(new DOMMatrix(getComputedStyle(e).transform).m41)<1&&+getComputedStyle(e).opacity===1')
    page.evaluate('rejectSwipe=true');assert '100px' in page.evaluate('drag(130,150,230,151,true)');page.wait_for_timeout(300);assert page.evaluate('calls')==[-1,1]
    assert motion.evaluate('e=>Math.abs(new DOMMatrix(getComputedStyle(e).transform).m41)<1&&+getComputedStyle(e).opacity===1')
    page.evaluate('drag(130,150,140,270,true)');assert page.evaluate('calls')==[-1,1]
    page.evaluate('drag(130,150,100,151,false)');page.wait_for_timeout(300);assert motion.evaluate('e=>Math.abs(new DOMMatrix(getComputedStyle(e).transform).m41)<1')
    browser.close()
print('PASS: player geometry 320–430px, green pause, wrapped mode, play/cover states, outgoing swipe never holds old artwork, native confirmation, rejection, vertical and cancelled gesture')
