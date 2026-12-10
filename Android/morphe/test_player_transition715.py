"""Chromium transition timing checks, not Android device or exact video pixel matching."""
from playwright.sync_api import sync_playwright
from build_desktop import mobile_styles
css=mobile_styles()
fixture='''<div id="mywave-root"><main class="mw-root"><section class="mw-hero"><div class="mw-center mw-center733"><div class="mw-mobile-hero-main"><div class="mw-hero-actions733 mw-player713"><div class="mw-track-motion712"><div class="mw-hero-heading733 mw-player-heading713"><h2 class="mw-player-heading715"><span class="mw-heading-idle715">Моя волна</span><span class="mw-heading-track715">Название длинной композиции</span></h2></div><div class="mw-player-stage713"><div class="mw-player-large713"><button class="mw-hero-play733">Play</button></div><div class="mw-player-cover713"><div class="mw-track-art712"></div></div></div></div><div class="mw-track-controls712 mw-player-row713"><button class="mw-track-round712 mw-player-small713">Ⅱ</button><div class="mw-player-mode713"><div class="mw-context-pill"><span class="mw-context-label">Играет в стиле «Название»</span><button class="mw-context-close">×</button></div></div><button class="mw-track-round712 mw-player-save713">⊕</button></div></div></div></div></section></main></div>'''
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox'])
    page=browser.new_page(viewport={'width':390,'height':720},is_mobile=True,has_touch=True)
    page.set_content('<meta name="viewport" content="width=device-width, initial-scale=1"><style>'+css+'</style>'+fixture)
    page.wait_for_timeout(400)
    p=page.locator('.mw-player713');idle=page.locator('.mw-heading-idle715');track=page.locator('.mw-heading-track715');large=page.locator('.mw-player-large713');cover=page.locator('.mw-player-cover713')
    opacity=lambda l:l.evaluate('e=>Number(getComputedStyle(e).opacity)')
    delays=lambda l:l.evaluate('e=>getComputedStyle(e).transitionDelay')
    assert opacity(idle)==1 and opacity(track)==0 and opacity(large)==1 and opacity(cover)==0
    p.evaluate("e=>e.classList.add('mw-now-active713')")
    assert '0.12s' in delays(track) and '0.1s' in delays(cover)
    page.wait_for_timeout(370)
    assert opacity(idle)==0 and opacity(track)==1 and opacity(large)==0 and opacity(cover)==1
    p.evaluate("e=>e.classList.remove('mw-now-active713')")
    assert '0.12s' in delays(idle) and '0.1s' in delays(large)
    page.wait_for_timeout(370)
    assert opacity(idle)==1 and opacity(track)==0 and opacity(large)==1 and opacity(cover)==0
    # Rapid reversal must converge without leaving both controls hidden.
    p.evaluate("e=>e.classList.add('mw-now-active713')");page.wait_for_timeout(70);p.evaluate("e=>e.classList.remove('mw-now-active713')");page.wait_for_timeout(400)
    assert opacity(idle)==1 and opacity(large)==1 and opacity(cover)==0
    page.emulate_media(reduced_motion='reduce');p.evaluate("e=>e.classList.add('mw-now-active713')");page.wait_for_timeout(30)
    assert opacity(track)==1 and opacity(cover)==1
    browser.close()
print('PASS: staggered outgoing/incoming controls in both directions, rapid reversal, reduced motion')
