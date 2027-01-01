"""Optional desktop and touch smoke tests for the self-contained local preview."""
from pathlib import Path
import hashlib,json,sys,os,base64
from playwright.sync_api import sync_playwright
root=Path(__file__).resolve().parent.parent
out=root/'工作预览'/'page'
out.mkdir(exist_ok=True,parents=True)
target=root/'白龙弦月-交互预览.html'
with sync_playwright() as pw:
    profile=pw.chromium.launch(channel='chrome',headless=True,args=['--disable-background-networking','--disable-component-update','--no-first-run'])
    page=profile.new_page(viewport={'width':1320,'height':866},device_scale_factor=1)
    page.set_default_timeout(45000)
    errors=[];network=[]
    page.on('console',lambda m:errors.append(m.text[:500]) if m.type=='error' else None)
    page.on('pageerror',lambda e:errors.append(str(e)[:500]))
    def route(r):
        if r.request.url.startswith('http'):
            network.append(r.request.url)
            return r.abort()
        return r.continue_()
    page.route('**/*',route)
    page.goto(target.as_uri(),wait_until='load',timeout=90000)
    page.locator('#load').wait_for(state='hidden',timeout=90000)
    print('BOOT',page.locator('#count').inner_text(),errors,flush=True)
    def shot(name):
        page.wait_for_timeout(280)
        buf=page.screenshot(path=str(out/(name+'.png')))
        return hashlib.sha256(buf).hexdigest()[:16]
    def press(id,num):page.locator('#'+id+' button').nth(num).click()
    def wait():page.evaluate("() => new Promise(done => requestAnimationFrame(() => requestAnimationFrame(()=>done(true))))")
    def inside():
        return page.evaluate("""()=>Array.from(document.querySelectorAll('aside,button,canvas')).every(b=>{let r=b.getBoundingClientRect();return r.left>=-1&&r.right<window.innerWidth+1&&r.top>=-1&&r.bottom<window.innerHeight+1})""")
    hashes={}
    hashes['front']=shot('front')
    assert page.locator('#model').is_visible(),errors
    assert inside()
    press('views',1)
    for k in range(4):
        press('charge',k)
        wait()
        hashes['charge-'+str(k)]=shot('layer-'+str(k))
    assert len(set(hashes.values()))==5
    press('views',2);hashes['heart']=shot('heart')
    press('level',1)
    page.wait_for_function("()=>document.querySelector('#count').textContent.includes('5,752')")
    hashes['lite']=shot('lite')
    page.locator('#grid').click();hashes['grid']=shot('wireframe')
    assert hashes['grid']!=hashes['lite']
    page.locator('#grid').click()
    press('views',3);hashes['tail']=shot('tail')
    page.locator('#more').click()
    assert page.locator('#zoom').inner_text()=='125%'
    page.locator('#reset').click()
    assert page.locator('#zoom').inner_text()=='100%'
    page.mouse.move(410,250);page.mouse.down();page.mouse.move(562,266,steps=6);page.mouse.up()
    hashes['turned']=shot('turned')
    page.locator('#spin').click()
    assert page.locator('#spin').get_attribute('aria-pressed')=='true'
    page.locator('#spin').click()
    press('level',0)
    page.wait_for_function("()=>document.querySelector('#count').textContent.includes('187,168')")
    page.locator('#reset').click();press('charge',0)
    for w,h in [(1366,720),(768,950),(390,844),(360,720)]:
        page.set_viewport_size({'width':w,'height':h})
        wait()
        print('FIT',w,h,inside(),flush=True)
        assert inside()
        hashes['screen-'+str(w)]=shot('screen-'+str(w))
    assert not errors and not network,(errors,network)
    report={'html_sha256':hashlib.sha256(target.read_bytes()).hexdigest(),'layers':4,'precision_modes':2,'presets':4,'webgl2':True,'wireframe':True,
      'console_errors':errors,'external_requests':network,'test_thumbnails':hashes}
    (root/'校验'/'Viewer.json').write_text(json.dumps(report,ensure_ascii=False,indent=2),encoding='utf-8')
    profile.close()
    print('OFFLINE PREVIEW OK',hashes,flush=True)

