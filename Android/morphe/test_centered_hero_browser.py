"""Android hero geometry against the real generated CSS; not an on-device test."""
from playwright.sync_api import sync_playwright
from build_desktop import build,mobile_styles

js=build();css=mobile_styles()
for selector in ('mw-hero-play733','mw-context-pill','mw-context-close','mw-tune-trigger734','mw-ai-toggle083'):
    assert selector in js
play='''<button class="mw-hero-play733" aria-label="Пауза"><span class="mw-play-swap735"><span class="mw-play-state735 is-current735"><svg viewBox="0 0 24 24"><path d="M6 4h4v16H6zM14 4h4v16h-4z"/></svg></span></span></button>'''
mode='''<div class="mw-context-pill"><span class="mw-context-label">Играет «День отца»</span><button class="mw-context-close">×</button></div>'''
tune='''<button class="mw-tune-trigger734">Настроить</button>'''
ai='''<button class="mw-ai-toggle083">AI</button>'''
def fixture(actions):
    return '<!doctype html><meta name="viewport" content="width=device-width, initial-scale=1"><style>'+css+'</style><div id="mywave-root"><main class="mw-root"><section class="mw-hero"><div class="mw-center mw-center733"><div class="mw-mobile-hero-main"><div class="mw-hero-heading733"><h2>Моя волна</h2></div><p class="mw-hero-subtitle733">Музыка, подобранная для тебя</p><div class="mw-hero-actions733">'+actions+'</div></div></div></section></main></div>'
def center(rect):return rect['x']+rect['width']/2
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox'])
    page=browser.new_page(viewport={'width':390,'height':720},is_mobile=True,has_touch=True)
    for w in (320,360,390,430):
        page.set_viewport_size({'width':w,'height':720})
        for control in (mode,tune):
            for show_ai in (False,True):
                page.set_content(fixture(play+control+(ai if show_ai else '')))
                p=page.locator('.mw-hero-play733').bounding_box();pill=page.locator('.mw-context-pill,.mw-tune-trigger734').bounding_box();actions=page.locator('.mw-hero-actions733').bounding_box()
                assert abs(p['width']-88)<1 and abs(p['height']-88)<1,(w,p)
                assert abs(center(p)-w/2)<1 and abs(center(pill)-w/2)<1,(w,p,pill)
                assert abs(pill['width']-260)<1 and pill['height']>=44,(w,pill)
                assert abs(pill['y']-p['y']-p['height']-14)<1,(w,p,pill)
                if show_ai:
                    b=page.locator('.mw-ai-toggle083').bounding_box()
                    assert b['x']>=p['x']+p['width'] and b['x']+b['width']<=w,(w,b)
                if control==mode:
                    label=page.locator('.mw-context-label');label.evaluate("e=>e.textContent='Играет в стиле «Очень длинное название любимого исполнителя и песни»'")
                    assert label.evaluate("e=>e.scrollWidth<=e.clientWidth+1&&e.scrollHeight<=e.clientHeight+1")
                    assert page.locator('.mw-context-close').bounding_box()['x']+36<=w
                assert actions['x']>=0
    browser.close()
print('PASS: centered 88px Play/Pause, 260px mode pill, AI does not shift center, full long mode labels, 320–430px mobile viewports')
