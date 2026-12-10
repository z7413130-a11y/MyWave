"""Mobile Chromium fixture: test nested chart/buttons and all four pages, not Android WebView."""
from pathlib import Path
from playwright.sync_api import sync_playwright
p=Path(__file__).resolve().parent
css=(p.parent/'desktop-093/style.css').read_text()+(p/'mobile.css').read_text()
gestures=(p/'mobile-gestures.js').read_text()
chart='<div class="mw-stats-chart712"><div class="mw-stats-chart-scroll712"><div class="mw-stats-bars712" style="grid-template-columns:repeat(30,minmax(0,1fr))">'+''.join('<div class="mw-stats-bar712"><button class="mw-stats-bar-target712"><i style="height:50%"></i></button><small>'+('10.12' if i%5==0 else '')+'</small></div>' for i in range(30))+'</div></div></div>'
slides=[f'<div class="mw-stats-panel712"><div class="mw-stats-pair712"><button style="height:80px">Today</button><button>All</button></div>{chart}</div>','<div class="mw-stats-panel712">'+''.join(f'<button class="mw-stats-artist712" style="width:100%;height:64px">Artist {i}</button>' for i in range(4))+'</div>','<div class="mw-stats-panel712"><div class="mw-stats-genres712" style="height:260px">Genres</div></div>','<div class="mw-stats-panel712"><div class="mw-stats-openings712" style="height:260px">Discoveries</div></div>']
html='<!doctype html><meta name="viewport" content="width=device-width, initial-scale=1"><style>'+css+'</style><div id="mywave-root"><main class="mw-root"><section class="mw-feature070 mw-stats712"><h2>Statistics</h2><div class="mw-mobile-stats-lane">'+''.join('<div class="mw-mobile-stats-slide">'+slide+'</div>' for slide in slides)+'</div></section><div style="height:1000px"></div></main></div>'
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox'])
    page=browser.new_page(viewport={'width':390,'height':720},is_mobile=True,has_touch=True)
    page.set_content(html)
    lane=page.locator('.mw-mobile-stats-lane'); box=lane.bounding_box(); assert box and 300<box['width']<390
    assert lane.evaluate('e=>e.children.length')==4
    assert lane.evaluate('e=>e.scrollWidth>e.clientWidth*3')
    assert page.locator('.mw-stats-chart-scroll712').evaluate("e=>getComputedStyle(e).overflowX==='visible'")
    c=page.context.new_cdp_session(page)
    def swipe(x1,y1,x2,y2):
        c.send('Input.dispatchTouchEvent',{'type':'touchStart','touchPoints':[{'x':x1,'y':y1}]})
        for i in range(1,13):
            c.send('Input.dispatchTouchEvent',{'type':'touchMove','touchPoints':[{'x':x1+(x2-x1)*i/12,'y':y1+(y2-y1)*i/12}]})
            page.wait_for_timeout(16)
        during=lane.evaluate('e=>e.scrollLeft')
        c.send('Input.dispatchTouchEvent',{'type':'touchEnd','touchPoints':[]});page.wait_for_timeout(650)
        return during
    x=box['x']; y=page.locator('.mw-stats-bars712').bounding_box()['y']+45
    # Gesture starts inside the actual 30-bar chart including its buttons, not header.
    during=swipe(x+box['width']-25,y,x+30,y)
    assert during>30,('not following finger',during)
    step=lane.evaluate('e=>e.children[1].offsetLeft-e.children[0].offsetLeft')
    assert abs(lane.evaluate('e=>e.scrollLeft')-step)<3,(lane.evaluate('e=>e.scrollLeft'),step)
    for i in [2,3]:
        swipe(x+box['width']-25,box['y']+100,x+30,box['y']+100)
        assert abs(lane.evaluate('e=>e.scrollLeft')-step*i)<3,(i,lane.evaluate('e=>e.scrollLeft'))
    for i in [2,1,0]:
        swipe(x+25,box['y']+100,x+box['width']-30,box['y']+100)
        assert abs(lane.evaluate('e=>e.scrollLeft')-step*i)<3,(i,lane.evaluate('e=>e.scrollLeft'))
    swipe(x+130,y+30,x+130,y-100)
    assert page.locator('#mywave-root').evaluate('e=>e.scrollTop')>30
    assert lane.evaluate('e=>e.scrollLeft')<3
    browser.close()
print('PASS: horizontal drag inside 30-bar chart and all card bodies, all 4 pages forward/back; vertical scroll preserved (mobile Chromium fixture)')
