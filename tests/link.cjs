// Real browser guest and a desktop UI host. Loopback only. Keep the
// random room fragment inside the child test pipe for the life of the run.
const assert=require('node:assert/strict')
const {spawn}=require('node:child_process')
const {resolve}=require('node:path')
const {mkdirSync}=require('node:fs')
const {chromium,webkit}=require('playwright')
const apple=process.argv.includes('--webkit')
const touch=apple || process.argv.includes('--touch')
const captures=process.env.CAPTURES
const wait=ms=>new Promise(r=>setTimeout(r,ms))
if(captures) mkdirSync(captures,{recursive:true})
async function run(){
  const key=require('node:crypto').randomBytes(4).toString('hex').toUpperCase()
  const game=process.env.PARTY_GAME
  const args=['--headless',...(!game?['--path','game']:[]),'--','--verify-link']
  const host=spawn(game || './tools/godot.sh',args,{stdio:['ignore','pipe','pipe'],env:{...process.env,PARTY_CHECK_KEY:key}})
  host.on('error',e=>errors.push(e.message))
  let log='',errors=[]
  host.stdout.on('data',b=>log+=b)
  host.stderr.on('data',b=>{
    log+=b
    if(/ERROR|FAIL|Parse Error/.test(b.toString()))errors.push(b.toString().slice(0,350))
  })
  const until=async (f,why,ms=25000)=>{
    const deadline=Date.now()+ms
    while(!f() && Date.now()<deadline && !errors.length && host.exitCode===null)await wait(80)
    assert.equal(errors.length,0,errors.join('\n'))
    assert.ok(f(),why)
  }
  let browser
  try{
    await until(()=>log.match(/^INVITATION (http:\/\/127\.0\.0\.1:\d+)$/m),'desktop lobby did not open')
    const url=log.match(/^INVITATION (http:\/\/127\.0\.0\.1:\d+)$/m)[1]+'/#'+key
    const base=new URL(url).origin
    const engine=apple?webkit:chromium
    browser=await engine.launch(apple?{}:{args:['--use-angle=metal','--disable-renderer-backgrounding']})
    const viewport=touch?{width:844,height:390}:{width:800,height:450}
    const page=await browser.newPage({viewport,isMobile:touch,hasTouch:touch})
    const s=Math.min(viewport.width/1600,viewport.height/900)
    const click=async (x,y)=>{
      const p=[(viewport.width-1600*s)/2+x*s,(viewport.height-900*s)/2+y*s]
      if(touch)await page.touchscreen.tap(...p)
      else await page.mouse.click(...p)
      await wait(800)
    }
    const shot=async name=>{if(captures) await page.screenshot({path:resolve(captures,name+'.png')})}
    const counts=[]
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',m=>{if(m.type()==='error')errors.push(m.text().slice(0,300))})
    page.on('request',req=>{
      if(req.url().includes('#') || /^https?:/.test(req.url()) && !req.url().startsWith(base+'/'))errors.push('unexpected request')
    })
    page.on('websocket',ws=>{
      if(ws.url()!==base.replace('http:','ws:')+'/room')errors.push('unexpected socket')
      const events={incoming:0,matches:0}
      counts.push(events)
      ws.on('framereceived',m=>{events.incoming++;if(m.payload.length>500)events.matches++})
    })
    await page.goto(url)
    const loaded=async ()=>{
      await page.waitForSelector('#loading',{state:'detached'})
      await wait(2100)
      assert.equal(page.url(),base+'/')
      assert.equal(await page.evaluate(()=>window.Party.guestOnly),true)
    }
    await loaded()
    await shot('entry')
    assert.equal(counts.length,0)
    await click(1190,747)
    await until(()=>counts[0]?.incoming>=3,'joined')
    await wait(2000)
    await shot('seats')
    await click(1260,795)
    await until(()=>log.includes('BOTH PLAYING') && counts[0].matches>0,'ready and launched')
    await wait(2450)
    await shot('play')
    await page.reload()
    await loaded()
    await until(()=>log.includes('BOTH REJOINED') && counts[1]?.matches>0,'same active seats after reload')
    await shot('resume')
    await page.close()
    await until(()=>log.includes('PASS desktop host'),'host did not close cleanly')
    await until(()=>host.exitCode!==null,'desktop exit')
    assert.equal(host.exitCode,0)
    assert.equal(log.includes(key),false,'host log must not expose the invitation')
    console.log('PASS desktop link',apple?'WebKit':touch?'Chromium touch':'Chromium desktop',counts)
  } finally {
    if(browser)await browser.close()
    if(host.exitCode===null)host.kill()
  }
}
run().catch(e=>{console.error(String(e).replace(/#\w{8}/g,'#…'));process.exitCode=1})
