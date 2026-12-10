"""Exercise the actual mobile CSS and palette controller in Chromium, not an Android device."""
from pathlib import Path
from playwright.sync_api import sync_playwright
from build_desktop import mobile_styles,build
here=Path(__file__).resolve().parent
runtime=(here/'visual-runtime.js').read_text();g=build();css=mobile_styles()
assert 'setWavePalette' not in g and 'mwPaletteBanks079(stage,MW_DEFAULT_PALETTE)' in g
colors=['#aa1122','#bb3322','#cc5522','#dd7722','#ee9933','#ffaa44']
clouds=''.join(f'<i class="mw-cloud-{i}"><span class="mw-palette-cloud079"></span></i>' for i in range(6))
html='''<!doctype html><meta name="viewport" content="width=device-width, initial-scale=1"><style>'''+css+'''</style><div id="mywave-root"><main class="mw-root"><section class="mw-hero is-playing wave-active"><div class="mw-orb-stage"><span class="mw-palette-glow079"></span><div class="mw-orb"><span class="mw-palette-core079"></span>'''+clouds+'''</div></div><div class="mw-center mw-center733"><div class="mw-mobile-hero-main"><h2>Моя волна</h2><div class="mw-hero-actions733"><button class="mw-hero-play733">Play</button><div class="mw-context-pill"><span class="mw-context-label">Играет в стиле «Очень длинное название любимого исполнителя и песни»</span><button class="mw-context-close">×</button></div><button class="mw-ai-toggle083">AI</button></div></div><div class="mw-tune-shell mw-tune-panel734 is-open734"><div class="mw-tune-clip"><div class="mw-tune-content"><div class="mw-tune-group"><h3>По настроению</h3><div class="mw-chips"><button class="mw-chip">Без ограничений</button><button class="mw-tune-chip713">Спокойное</button><button class="mw-tune-chip713">Энергичное</button></div></div><div class="mw-tune-footer713"><button class="mw-reset">Сбросить</button><button class="mw-tune-done">Готово</button></div></div></div></div></div></section></main></div><script>'''+runtime+'''
window.banks=mwPaletteBanks079(document.querySelector('.mw-orb-stage'),['#514762','#60546e','#3e4c65','#554a61','#776986','#9586a1']);window.animation=document.querySelector('.mw-cloud-0').getAnimations()[0];</script>'''
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox'])
    page=browser.new_page(viewport={'width':390,'height':720},is_mobile=True,has_touch=True)
    page.set_content(html);page.wait_for_timeout(150)
    cloud=page.locator('.mw-palette-cloud079').first
    stage=page.locator('.mw-orb-stage'); start=page.evaluate('animation.currentTime')
    page.evaluate('(p)=>banks.set(p)',colors);page.wait_for_timeout(200)
    opacity=float(cloud.evaluate("e=>getComputedStyle(e,'::after').opacity"));assert 0<opacity<1,opacity
    assert cloud.evaluate("e=>getComputedStyle(e,'::before').backgroundColor")=='rgb(81, 71, 98)'
    assert cloud.evaluate("e=>getComputedStyle(e,'::after').backgroundColor")=='rgb(170, 17, 34)'
    assert page.evaluate('animation===document.querySelector(\'.mw-cloud-0\').getAnimations()[0] && animation.currentTime>0')
    assert page.evaluate('animation.currentTime')>start
    for n in range(12):page.evaluate('(n)=>banks.set(Array(6).fill("#"+n.toString(16).padStart(6,"0")))',n)
    assert stage.evaluate("e=>e.style.getPropertyValue('--mw-bank-b0')")=='#aa1122'
    page.wait_for_timeout(1700)
    assert stage.evaluate("e=>e.style.getPropertyValue('--mw-bank-a0')")=='#00000b'
    assert page.evaluate('animation===document.querySelector(\'.mw-cloud-0\').getAnimations()[0]')
    for w in [320,360,390,430]:
        page.set_viewport_size({'width':w,'height':720})
        label=page.locator('.mw-context-label'); assert label.evaluate("e=>getComputedStyle(e).whiteSpace==='normal' && e.scrollWidth<=e.clientWidth+1 && e.scrollHeight<=e.clientHeight+1"),w
        assert page.locator('.mw-context-close').bounding_box()['x']+page.locator('.mw-context-close').bounding_box()['width']<=w
        for btn in page.locator('.mw-tune-panel734 button').all():
            b=btn.bounding_box();assert b['height']>=43 and b['x']>=-1 and b['x']+b['width']<=w+1,(w,b)
    browser.close()
print('PASS: actual CSS crossfade, stable cloud animation, latest of 12 rapid updates, full mode text and mobile touch targets at 320–430px')
