import sys, time, os, json
from playwright.sync_api import sync_playwright
with sync_playwright() as pw:
 browser=pw.chromium.launch(executable_path='/usr/bin/google-chrome',args=['--enable-unsafe-swiftshader','--use-angle=swiftshader','--disable-dev-shm-usage'])
 page=browser.new_page(viewport=dict(width=852,height=393),has_touch=True,is_mobile=True,device_scale_factor=1)
 errors=[]
 def console(msg):
  if msg.type=='error' or 'SCRIPT ERROR' in msg.text or 'Godot Engine' in msg.text:
   print(msg.text[:340],flush=True)
   if 'SCRIPT ERROR' in msg.text: errors.append(msg.text)
 page.on('console',console)
 page.on('pageerror',lambda e:errors.append(str(e)))
 page.on("requestfailed",lambda r:print('Network failure',r.url[:160]))
 page.add_init_script("""if(window.AudioContext){window.acs=[];window.AudioContext=class extends AudioContext{constructor(...args){super(...args);window.acs.push(this)}}}""")
 page.on("response",lambda r:errors.append(r.url) if r.status>=400 and 'worklet' in r.url else None)
 page.goto('https://rai515515.github.io/borrowed-seconds-3d/s9/',wait_until='domcontentloaded')
 def snap(n):
  page.screenshot(path='shots/'+n+'.jpg',quality=82)
  print('Captured',n,flush=True)
 page.wait_for_selector('iframe')
 frame=page.frame_locator('iframe')
 frame.locator('#canvas').wait_for(state='attached',timeout=60000)
 def fit():
  w,h=page.evaluate('[innerWidth,innerHeight]')
  a=page.locator('iframe').bounding_box()
  b=frame.locator('#canvas').bounding_box()
  print('Frame',w,h,a,b,flush=True)
  assert b['width']>300 and b['height']>200 and b['x']>=-1 and b['y']>=-1 and b['x']+b['width']<=w+1 and b['y']+b['height']<=h+1
 try:
  frame.locator('#status').wait_for(state='hidden',timeout=160000)
  page.wait_for_timeout(7000);snap('1_title');fit()
  page.touchscreen.tap(174,197);page.wait_for_timeout(9000);snap('2_open')
  page.keyboard.down('Space');page.wait_for_timeout(4500);page.keyboard.up('Space')
  page.wait_for_timeout(4500);snap('3_wake')
  page.keyboard.press('Escape');page.wait_for_timeout(6000)
  page.touchscreen.tap(425,200)
  page.wait_for_timeout(3800);snap('4_play')
  page.set_viewport_size({'width':790,'height':320})
  page.wait_for_timeout(2400);fit();snap('5_short')
  page.set_viewport_size({'width':852,'height':393})
  page.wait_for_timeout(2400);fit();snap('6_restore')
  page.touchscreen.tap(693,295);page.wait_for_timeout(2000);snap('6_tray')
  page.touchscreen.tap(693,295)
  client=page.context.new_cdp_session(page)
  def drag(kind,points):
   client.send("Input.dispatchTouchEvent",dict(type=kind,touchPoints=points))
  drag("touchStart",[dict(x=120,y=285,id=1)])
  drag("touchMove",[dict(x=120,y=176,id=1)])
  page.wait_for_timeout(16000);drag("touchEnd",[]);snap("8_market")
  for i in range(4):
   page.touchscreen.tap(802,348);page.wait_for_timeout(780)
  snap("9_attack")
  states=frame.locator('#canvas').evaluate("c=>window.acs.map(a=>a.state)")
  print('Captured audio',states);assert 'running' in states
  print('Javascript and script errors',errors[:8]);assert not errors
 finally:
  snap('7_last');browser.close()
