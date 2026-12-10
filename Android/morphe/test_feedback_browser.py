"""Verify actual mobile stylesheet geometry, cover retention, and CSS color transitions in Chromium."""
from pathlib import Path
from playwright.sync_api import sync_playwright
from build_desktop import build,mobile_styles
css=mobile_styles();g=build();a=g.index('const MW_DEFAULT_PALETTE=');b=g.index('// Preserve cloud phase',a);palette=g[a:b]
html='''<!doctype html><meta name="viewport" content="width=device-width, initial-scale=1"><style>'''+css+'''</style><div id="mywave-root"><main class="mw-root"><section class="mw-hero"><div class="mw-orb-stage"><div class="mw-orb"></div></div><div class="mw-center mw-center733"><div class="mw-mobile-hero-main"><div class="mw-hero-heading733"><h2>Моя волна</h2></div><p class="mw-hero-subtitle733">Музыка, подобранная для тебя</p><div class="mw-hero-actions733"><button class="mw-hero-play733">Play</button><button class="mw-tune-trigger734">Настроить</button></div></div><div class="mw-toast-stack085"><div class="mw-notice-row086"><div class="mw-notice-clip086"><div class="mw-toast085 is-error">Ошибка</div></div></div></div><div class="mw-ai-reveal083 is-open083"><div class="mw-ai-clip083"><div class="mw-ai-area080"><form class="mw-ai-prompt080"><input placeholder="AI"/></form><small>Описание</small></div></div></div></div></section><div class="mw-extras070" style="min-height:1200px"></div></main></div>'''
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox'])
    page=browser.new_page(viewport={'width':390,'height':720},is_mobile=True,has_touch=True)
    for height in [720,460]:
        page.set_viewport_size({'width':390,'height':height});page.set_content(html);page.wait_for_timeout(350)
        btn=page.locator('.mw-hero-actions733');toast=page.locator('.mw-toast-stack085');ai=page.locator('.mw-ai-area080');orb=page.locator('.mw-orb')
        old=[e.bounding_box() for e in [btn,toast,ai,orb]]
        page.locator('.mw-hero').evaluate("e=>e.classList.add('mw-mobile-feedback078')");page.wait_for_timeout(350)
        new=[e.bounding_box() for e in [btn,toast,ai,orb]]
        assert abs(old[0]['y']-new[0]['y'])<1 and abs(old[3]['width']-new[3]['width'])<1
        assert old[1]['y']-new[1]['y']>=60 and old[2]['y']-new[2]['y']>=60,(height,old,new)
        assert new[1]['y']>=new[0]['y']+new[0]['height']-1,(height,new)
        assert new[2]['y']>=new[1]['y']+new[1]['height']-1,(height,new)
        page.locator('input').focus();assert page.locator('input').evaluate('e=>document.activeElement===e')
    # Call the exact generated palette loader with blank and failing image data.
    page.evaluate('''() => {window.paletteChanges=[];window.realImage=window.Image;window.Image=class {set src(v){queueMicrotask(()=>this.onerror?.())}};}''')
    page.evaluate('''() => {'''+palette+'''\n mwLoadCoverPalette('',p=>paletteChanges.push(p),true);mwLoadCoverPalette('https://invalid.example/a',p=>paletteChanges.push(p),true);mwLoadCoverPalette('',p=>paletteChanges.push(p));}''')
    page.wait_for_timeout(50);assert page.evaluate('paletteChanges.length')==1
    page.evaluate('() => {window.Image=window.realImage;}')
    page.locator('.mw-hero').evaluate("e=>{e.style.setProperty('--mw-cover-0','#ff0000')}")
    page.wait_for_timeout(200);color=page.locator('.mw-hero').evaluate("e=>getComputedStyle(e).getPropertyValue('--mw-cover-0')")
    assert color not in ('rgb(255, 0, 0)','#ff0000'),color
    page.wait_for_timeout(1300);assert page.locator('.mw-hero').evaluate("e=>getComputedStyle(e).getPropertyValue('--mw-cover-0')") in ('rgb(255, 0, 0)','#ff0000')
    browser.close()
print('PASS: feedback moves closer on full/keyboard-sized viewport, controls and orb geometry unchanged, no overlap, palette retained on failure and CSS colors interpolate')
