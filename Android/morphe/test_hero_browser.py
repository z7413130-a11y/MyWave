"""Exercise mobile swipe/gradient with actual touch events in Chromium, not Android."""
from pathlib import Path
from playwright.sync_api import sync_playwright
p=Path(__file__).resolve().parent
css=(p.parent/'desktop-093/style.css').read_text()+(p/'mobile.css').read_text()
js=(p/'mobile-gestures.js').read_text()
html='<!doctype html><meta name="viewport" content="width=device-width, initial-scale=1"><style>'+css+'</style><div id="mywave-root"><main class="mw-root"><section class="mw-hero"><div class="mw-orb-stage"><div class="mw-orb"></div></div><div class="mw-center mw-center733"><div class="mw-mobile-hero-main"><h2>Wave</h2><button id="play">Play</button></div></div></section><div class="mw-extras070" style="min-height:1200px;background:#282828">Day</div></main></div><script>'+js+'''\nwindow.skips=[];window.taps=0;let el=document.querySelector('.mw-mobile-hero-main');let p=window.__mwHeroGestureProps(()=>true,d=>window.skips.push(d));for(const [k,v] of Object.entries(p))el.addEventListener(k==='onClickCapture'?'click':k.slice(2).toLowerCase(),v,k==='onClickCapture');document.querySelector('#play').addEventListener('click',()=>window.taps++);window.__mwAttachShade(document.querySelector('main'));</script>'''
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox'])
    page=browser.new_page(viewport={'width':390,'height':720},is_mobile=True,has_touch=True)
    page.set_content(html);page.wait_for_timeout(150)
    hero=page.locator('.mw-mobile-hero-main').bounding_box();assert hero and hero['height']>=380
    ring=page.locator('.mw-orb').bounding_box();assert ring and ring['width']>=390
    main=page.locator('main');assert main.evaluate("e=>parseFloat(e.style.getPropertyValue('--mw-focus-shade-height'))")>0
    assert main.evaluate("e=>getComputedStyle(e,'::after').pointerEvents")=='none'
    c=page.context.new_cdp_session(page)
    def drag(x,y,x2,y2):
        c.send('Input.dispatchTouchEvent',{'type':'touchStart','touchPoints':[{'x':x,'y':y}]})
        for i in range(1,11):
            c.send('Input.dispatchTouchEvent',{'type':'touchMove','touchPoints':[{'x':x+(x2-x)*i/10,'y':y+(y2-y)*i/10}]});page.wait_for_timeout(20)
        c.send('Input.dispatchTouchEvent',{'type':'touchEnd','touchPoints':[]});page.wait_for_timeout(150)
    y=hero['y']+hero['height']/3
    drag(320,y,70,y);drag(70,y,320,y)
    assert page.evaluate('skips')==[-1,1],page.evaluate('skips')
    page.wait_for_timeout(450);page.locator('#play').tap();assert page.evaluate('taps')==1
    drag(195,y+150,195,y-75)
    assert page.evaluate('skips')==[-1,1]
    assert page.locator('#mywave-root').evaluate('e=>e.scrollTop')>80
    page.wait_for_timeout(200)
    assert main.evaluate("e=>parseFloat(e.style.getPropertyValue('--mw-focus-shade-opacity'))")<.6
    browser.close()
print('PASS: enlarged ring, left/right player gestures, button tap, vertical scroll, non-interactive shade fades (mobile Chromium fixture)')
