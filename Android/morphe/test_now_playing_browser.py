"""Actual generated mobile CSS and gesture handler, exercised in Chromium fixtures."""
from pathlib import Path
from playwright.sync_api import sync_playwright
from build_desktop import build,mobile_styles
css=mobile_styles();js=build();here=Path(__file__).parent
assert 'h(MyWaveNowPlaying712,{now,playing,busy,onToggle:toggleWave,onError:notifyLocal085})' in js
assert 'P.setHeart(uri,value)' in js
assert 'window.__mwTrackConfirmed712?.(el,dir)' in js
fixture='''<div id="mywave-root"><main class="mw-root"><section class="mw-hero"><div class="mw-center mw-center733"><div class="mw-mobile-hero-main"><div class="mw-hero-heading733"><h2>Моя волна</h2></div><p class="mw-hero-subtitle733">Музыка, подобранная для тебя</p><div class="mw-hero-actions733 mw-now-active712"><div class="mw-mobile-now712"><div class="mw-track-motion712"><div class="mw-track-art712"></div><div class="mw-track-controls712"><button class="mw-track-round712">Ⅱ</button><div class="mw-track-title712">Очень длинное название музыкальной композиции</div><button class="mw-track-round712">♡</button></div></div></div><button class="mw-hero-play733">Play</button><button class="mw-tune-trigger734">Настроить</button><button class="mw-ai-toggle083">AI</button></div></div><div class="mw-ai-reveal083 is-open083"><div class="mw-ai-clip083"><div class="mw-ai-area080"><input placeholder="AI"/></div></div></div></div></section><div style="height:700px"></div></main></div>'''
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox']);page=browser.new_page(viewport={'width':390,'height':720},is_mobile=True,has_touch=True)
    for w in (320,360,390,430):
        for height in (430,720):
            page.set_viewport_size({'width':w,'height':height});page.set_content('<meta name="viewport" content="width=device-width, initial-scale=1"><style>'+css+'</style>'+fixture)
            page.wait_for_timeout(350)
            art=page.locator('.mw-track-art712').bounding_box();row=page.locator('.mw-track-controls712').bounding_box();tune=page.locator('.mw-tune-trigger734').bounding_box();ai=page.locator('.mw-ai-toggle083').bounding_box();inputbox=page.locator('input').bounding_box()
            assert abs(art['x']+art['width']/2-w/2)<1,(w,art)
            assert art['y']+art['height']<row['y'] and row['y']+row['height']<=tune['y']+1,(art,row,tune)
            assert tune['x']+tune['width']<=ai['x']+1 and ai['x']+ai['width']<=w,(w,tune,ai)
            assert inputbox['y']>=tune['y']+tune['height']-1,(inputbox,tune)
            assert page.locator('.mw-hero-play733').is_hidden()
    page.set_viewport_size({'width':390,'height':720});page.set_content('<meta name="viewport" content="width=device-width, initial-scale=1"><style>'+css+'</style>'+fixture);page.add_script_tag(content=(here/'mobile-gestures.js').read_text());page.wait_for_timeout(350)
    page.evaluate('''() => {window.calls=[];const hero=document.querySelector('.mw-mobile-hero-main');const p=window.__mwHeroGestureProps(()=>true,d=>{calls.push(d);});window.drag=(x,y,x2,y2,finish)=>{const e=(a,b)=>({currentTarget:hero,isPrimary:true,pointerType:'touch',pointerId:1,clientX:a,clientY:b});p.onPointerDown(e(x,y));p.onPointerMove(e(x2,y2));const style=hero.querySelector('.mw-track-motion712').style.transform;if(finish)p.onPointerUp(e(x2,y2));else p.onPointerCancel(e(x2,y2));return style;}}''')
    assert '-100px' in page.evaluate('drag(230,150,130,151,true)');page.wait_for_timeout(20);assert page.evaluate('calls')==[-1]
    page.evaluate("() => {const e=document.querySelector('.mw-track-motion712');const hero=e.closest('.mw-mobile-hero-main');delete hero.dataset.mwSwipePending;window.__mwTrackConfirmed712(e,-1);}");page.wait_for_timeout(320)
    assert page.locator('.mw-track-motion712').evaluate('e=>Math.abs(new DOMMatrix(getComputedStyle(e).transform).m41)<1')
    assert '100px' in page.evaluate('drag(130,150,230,151,true)');page.wait_for_timeout(20);assert page.evaluate('calls')==[-1,1]
    page.wait_for_timeout(1200);assert page.locator('.mw-track-motion712').evaluate('e=>Math.abs(new DOMMatrix(getComputedStyle(e).transform).m41)<1')
    page.evaluate('drag(130,150,140,270,true)');assert page.evaluate('calls')==[-1,1]
    page.evaluate('drag(130,150,100,151,false)');page.wait_for_timeout(300);assert page.locator('.mw-track-motion712').evaluate('e=>Math.abs(new DOMMatrix(getComputedStyle(e).transform).m41)<1')
    browser.close()
print('PASS: active artwork, player row, AI/filter geometry 320–430px, finger following, both directions, confirmed and unconfirmed transitions, cancellation')
