"""Exercise the actual 0.7.17 Canvas runtime in Chromium (not Android)."""
from pathlib import Path
from playwright.sync_api import sync_playwright
from build_desktop import mobile_styles,build
here=Path(__file__).resolve().parent
runtime=(here/'visual-runtime.js').read_text();g=build();css=mobile_styles()
assert 'ctx.stroke(' not in runtime and 'ctx.lineWidth' not in runtime
assert 'setWavePalette' not in g and 'mwWaveRenderer716(canvas,MW_DEFAULT_PALETTE)' in g
assert "className:'mw-wave-canvas716'" in g
colors=['#aa1122','#bb3322','#cc5522','#dd7722','#ee9933','#ffaa44']
html='''<!doctype html><meta name="viewport" content="width=device-width, initial-scale=1"><style>'''+css+'''</style><div id="mywave-root"><main class="mw-root"><section class="mw-hero wave-active"><div class="mw-orb-stage mw-wave-stage716"><canvas class="mw-wave-canvas716"></canvas></div><div class="mw-center mw-center733"><div class="mw-mobile-hero-main"><h2>Моя волна</h2><div class="mw-hero-actions733"><button class="mw-hero-play733">Play</button><div class="mw-context-pill"><span class="mw-context-label">Играет в стиле «Очень длинное название любимого исполнителя и песни»</span><button class="mw-context-close">×</button></div><button class="mw-ai-toggle083">AI</button></div></div></div></section></main></div><script>'''+runtime+'''
window.canvas=document.querySelector('canvas');window.wave=mwWaveRenderer716(canvas,['#514762','#60546e','#3e4c65','#554a61','#776986','#9586a1']);window.energy=()=>{const p=canvas.getContext('2d').getImageData(0,0,canvas.width,canvas.height).data;let r=0,g=0,b=0,a=0;for(let i=0;i<p.length;i+=4){r+=p[i]*p[i+3];g+=p[i+1]*p[i+3];b+=p[i+2]*p[i+3];a+=p[i+3];}return {r,g,b,a};};</script>'''
with sync_playwright() as pw:
    browser=pw.chromium.launch(executable_path='/usr/bin/chromium',headless=True,args=['--no-sandbox'])
    page=browser.new_page(viewport={'width':390,'height':720},is_mobile=True,has_touch=True)
    page.set_content(html);page.wait_for_timeout(200)
    assert page.evaluate('energy().g>energy().r*1.5 && energy().a>10000')
    phase=page.evaluate('wave.snapshot().phase');before=page.evaluate('energy()')
    page.evaluate('(p)=>wave.setPalette(p)',colors);page.wait_for_timeout(180)
    assert page.evaluate('wave.snapshot().active')==0
    assert page.evaluate('energy().g>energy().r*1.5') # cover never recolors paused state
    page.evaluate('wave.setPlaying(true)');page.wait_for_timeout(300)
    assert .05<page.evaluate('wave.snapshot().active')<.95
    assert page.evaluate('energy().a')>10000
    page.wait_for_timeout(850)
    assert page.evaluate('wave.snapshot().active')==1
    assert page.evaluate('energy().r>energy().g*1.25')
    assert page.evaluate('wave.snapshot().phase')>phase
    page.screenshot(path='/tmp/mw717-playing.png')
    # A saturated violet cover, similar in hue to the visual reference, must
    # remain dark and chromatic, not turn into a white outline.
    page.evaluate('wave.setPalette(["#231567","#39238d","#130c43","#4135a1","#352382","#9584c9"])');page.wait_for_timeout(1000)
    assert page.evaluate('energy().b>energy().r*1.35 && energy().b>energy().g*1.35')
    page.screenshot(path='/tmp/mw717-violet.png')
    # Reverse mid-transition: keep the current color and morph instead of snapping.
    page.evaluate('wave.setPlaying(false)');page.wait_for_timeout(200)
    before=page.evaluate('wave.snapshot().active');assert 0<before<1
    page.evaluate('wave.setPlaying(true)');after=page.evaluate('wave.snapshot().active');assert abs(after-before)<.15
    for n in range(12):page.evaluate('(n)=>wave.setPalette(Array(6).fill("#"+n.toString(16).padStart(6,"0")))',n)
    page.wait_for_timeout(1050)
    assert page.evaluate('wave.snapshot().palette[0]')=='#00000b'
    assert page.evaluate('wave.snapshot().cover[0][2]')==11
    assert page.evaluate('canvas===document.querySelector("canvas")')
    page.evaluate('wave.setPlaying(false)');page.wait_for_timeout(850)
    assert page.evaluate('wave.snapshot().active')==0 and page.evaluate('energy().g>energy().r*1.5')
    page.screenshot(path='/tmp/mw717-paused.png')
    page.evaluate('wave.setVisible(false)');before=page.evaluate('wave.snapshot().phase');page.wait_for_timeout(150)
    assert page.evaluate('wave.snapshot().phase')==before and not page.evaluate('wave.snapshot().pending')
    page.evaluate('wave.setVisible(true);wave.setPerformance(true)');page.wait_for_timeout(1050)
    assert not page.evaluate('wave.snapshot().pending')
    page.emulate_media(reduced_motion='reduce');page.evaluate('wave.setPlaying(true)');page.wait_for_timeout(100)
    assert page.evaluate('wave.snapshot().active')==1 and not page.evaluate('wave.snapshot().pending')
    for w in [320,360,390,430]:
        page.set_viewport_size({'width':w,'height':720});page.wait_for_timeout(100)
        assert page.evaluate('canvas.width<=420 && canvas.height<=540')
    page.evaluate('wave.dispose()');browser.close()
print('PASS: actual canvas idle/cover color, continuous morph, reversal, latest of 12 rapid updates, visibility, performance/reduced-motion, bounded surface')
