"""Optional local mobile Chromium layout/gesture smoke test (not Android WebView)."""
from pathlib import Path
from playwright.sync_api import sync_playwright
p=Path(__file__).resolve().parent
css=(p.parent/'desktop-093/style.css').read_text()+(p/'mobile.css').read_text()
html='<!doctype html><meta name="viewport" content="width=device-width, initial-scale=1"><style>'+css+'</style><div id="mywave-root"><main class="mw-root"><section class="mw-feature070 mw-stats712"><h2>Statistics</h2><div class="mw-mobile-stats-lane">'+''.join('<div class="mw-mobile-stats-slide"><div class="mw-stats-panel712" style="height:260px;background:#282828">Page '+str(i+1)+'</div></div>' for i in range(4))+'</div></section><div style="height:1000px"></div></main></div>'
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox'])
    page=browser.new_page(viewport={'width':390,'height':720},is_mobile=True,has_touch=True)
    page.set_content(html)
    lane=page.locator('.mw-mobile-stats-lane'); box=lane.bounding_box(); assert box and 300<box['width']<390
    assert lane.evaluate('e=>e.children.length')==4
    assert lane.evaluate('e=>e.scrollWidth>e.clientWidth*3')
    c=page.context.new_cdp_session(page)
    def swipe(x1,y1,x2,y2):
        c.send('Input.dispatchTouchEvent',{'type':'touchStart','touchPoints':[{'x':x1,'y':y1}]})
        for i in range(1,13):
            c.send('Input.dispatchTouchEvent',{'type':'touchMove','touchPoints':[{'x':x1+(x2-x1)*i/12,'y':y1+(y2-y1)*i/12}]})
            page.wait_for_timeout(16)
        during=lane.evaluate('e=>e.scrollLeft')
        c.send('Input.dispatchTouchEvent',{'type':'touchEnd','touchPoints':[]});page.wait_for_timeout(650)
        return during
    x=box['x']; y=box['y']+100
    during=swipe(x+box['width']-25,y,x+30,y)
    assert during>30,('not following finger',during)
    step=lane.evaluate('e=>e.children[1].offsetLeft-e.children[0].offsetLeft')
    assert abs(lane.evaluate('e=>e.scrollLeft')-step)<3, (lane.evaluate('e=>e.scrollLeft'),step)
    swipe(x+25,y,x+box['width']-30,y)
    assert lane.evaluate('e=>e.scrollLeft')<3
    swipe(x+130,y+100,x+130,y-80)
    assert page.locator('#mywave-root').evaluate('e=>e.scrollTop')>30
    assert lane.evaluate('e=>e.scrollLeft')<3
    browser.close()
print('PASS: touch drag moves lane before release, snaps forward/back, vertical scroll remains available (mobile Chromium fixture)')
