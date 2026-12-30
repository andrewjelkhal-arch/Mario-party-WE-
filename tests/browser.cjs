// Browser check for the local private launcher or the dedicated game site.
// Playwright is a separate test dependency. The shipped game uses none.
const {chromium}=require('playwright')
const assert=require('node:assert/strict')
const {resolve}=require('node:path')
const {mkdirSync}=require('node:fs')
const base=new URL(process.env.PARTY_ORIGIN||'http://127.0.0.1:8787/').origin+'/'
assert.ok(new URL(base).hostname==='127.0.0.1'||
  /^https:\/\/(?:[a-z0-9]+--)?capitalist-party\.netlify\.app\/$/.test(base),
  'Use an isolated local service or the dedicated game site.')
const captures=process.env.CAPTURES
if(captures)mkdirSync(captures,{recursive:true})
const sleep=ms=>new Promise(resolve=>setTimeout(resolve,ms))
const errors=[]
async function until(predicate,label,timeout=18000) {
  const end=Date.now()+timeout
  while(!predicate() && Date.now()<end) {
    if(errors.length) throw Error(errors.join('\n'))
    await sleep(125)
  }
  assert.ok(predicate(),label)
}
async function open(browser,url,label) {
  const page=await browser.newPage({viewport:{width:800,height:450}})
  const stats={sent:0,received:0,closed:false,heavy:0,links:0}
  page.on('console',m=>{if(m.type()==='error')errors.push(label+' '+m.text().replace(/#[A-Fa-f0-9]{8}/g,'#private').slice(0,220))})
  page.on('pageerror',e=>errors.push(e.message))
  page.on('dialog',async popup=>{
    errors.push('Unexpected unmasked browser dialog')
    await popup.dismiss()
  })
  page.on('request',req=>{
    if(req.url().match(/^https?:/)&&!req.url().startsWith(base))errors.push('Unexpected origin')
    if(req.url().includes('#'))errors.push('Key sent with request')
  })
  page.on('websocket',ws=>{
    const link=++stats.links
    stats.closed=false
    assert.equal(new URL(ws.url()).pathname,'/room')
    assert.equal(new URL(ws.url()).search,'')
    ws.on('framesent',()=>stats.sent++)
    ws.on('framereceived',m=>{
      stats.received++
      if(m.payload.length>240)stats.heavy++
    })
    ws.on('close',()=>{if(link===stats.links)stats.closed=true})
  })
  await page.goto(url)
  await page.waitForSelector('#loading',{state:'detached',timeout:90000})
  // Emulate copying inside an isolated page without touching the OS clipboard.
  await page.evaluate(()=>{document.execCommand=cmd=>{
    if(cmd!=='copy')return false
    window.copiedInvite=document.activeElement?.value
    return !!window.copiedInvite
  }})
  await page.waitForTimeout(1700)
  const click=async(x,y)=>{await page.mouse.click(x,y);await page.waitForTimeout(680)}
  const shot=async(name)=>{
    if(captures)await page.screenshot({path:resolve(captures,name+'.png'),timeout:25000})
  }
  return {page,click,shot,stats}
}
async function resumeTab(h, label, board=false) {
  const old=h.stats.links, before=h.stats.heavy
  const hasSeat=()=>h.page.evaluate(()=>{
    const saved=JSON.parse(sessionStorage.getItem('bullion-bay-seat-v1')||'null')
    if(!saved)return false
    const r=JSON.parse(saved.room)
    return r.token.length===48 && !r.pin && !r.state && !r.wallet && r.pads.length===1 && saved.expires>Date.now()
  })
  assert.ok(await hasSeat(),'private tab has a short-lived seat before reload')
  await h.page.reload()
  await h.page.waitForSelector('#loading',{state:'detached',timeout:40000})
  await until(()=>h.stats.links>old && (!board || h.stats.heavy>before),'reload '+label,24000)
  await sleep(1800)
  await h.shot(label+'-resumed')
  assert.equal(h.page.url(),base)
  const second=await h.page.evaluate(()=>performance.getEntriesByType('resource')
    .filter(r=>r.name.endsWith('/index.pck')||r.name.endsWith('/index.wasm'))
    .map(r=>[r.transferSize,r.decodedBodySize]))
  // Chromium's ephemeral sessions decline large cache entries. The host
  // uses a clean regular profile. Both still have to recover their seats.
  if(board&&base.startsWith('http:'))assert.ok(second.length>=2 && second.every(([bytes,size])=>bytes<4096 && size>1000000),
    'revalidate game and engine instead of downloading again '+JSON.stringify(second))
  console.log((board?'Regular':'Private')+' reload / '+label+' / '+second.reduce((sum,pair)=>sum+pair[0],0)+' transfer bytes')
  assert.ok(await hasSeat(),'seat remembered after reload')
  assert.equal(h.stats.closed,false)
}
async function party(browser,host) {
  const h=await open(host,base,'organizer')
  await h.click(151,250) // host
  await h.shot('host-setup')
  await h.click(585,375) // open
  await h.shot('create-lobby')
  await until(()=>h.stats.received>=4,'create browser lobby',32000)
  await sleep(2150)
  await h.click(707,69)
  await h.page.waitForFunction(()=>!!window.copiedInvite,null,{timeout:7500})
  const link=await h.page.evaluate(()=>window.copiedInvite)
  assert.ok(link.startsWith(base+'#') && /#[A-F0-9]{8}$/.test(link),'valid private link')
  const g=await open(browser,link,'guest')
  assert.ok(g.page.url()===base,'remove key from address bar')
  assert.equal(await g.page.evaluate(()=>window.Party.takeKey()),'','discard incoming link after opening')
  await g.click(113,272) // Paste invite
  const field=g.page.locator('#private-key')
  await field.waitFor({state:'visible',timeout:5000})
  assert.equal(await field.getAttribute('type'),'password')
  await field.fill('12341234')
  await g.shot('masked')
  await g.page.keyboard.press('Escape')
  await field.waitFor({state:'hidden',timeout:4000})
  assert.equal(await field.inputValue(),'')
  await sleep(700)
  assert.equal(g.stats.links,0,'opening or cancelling does not join')
  await g.click(212,272) // Clear the invite on the game screen
  // Synthetic shortcut only. Never access the system clipboard during tests.
  await g.page.evaluate(()=>window.dispatchEvent(new KeyboardEvent('keydown',{key:'v',ctrlKey:true})))
  await field.waitFor({state:'visible',timeout:5000})
  await field.fill(link)
  await g.page.keyboard.press('Enter')
  await field.waitFor({state:'hidden',timeout:4000})
  assert.equal(await field.inputValue(),'')
  await sleep(1450)
  assert.equal(g.stats.links,0,'let the guest check seats first')
  await g.click(580,375)
  await until(()=>g.stats.received>=3 && h.stats.received>=5,'two participants joined')
  await sleep(2000)
  await g.shot('guest-lobby')
  await h.click(404,398) // Move players
  await h.click(514,231) // guest in seat 2
  await h.click(312,286) // seat 3
  await sleep(1000)
  await h.shot('host-order')
  await g.shot('guest-moved')
  await h.click(618,76)
  await resumeTab(g,'guest-lobby')
  await h.click(590,398) // No ready yet. Confirm or wait.
  await h.shot('ready-check')
  await h.click(292,302) // Wait
  await g.click(632,396) // Ready
  await sleep(1000)
  await h.shot('confirmed')
  const prev=g.stats.heavy
  await h.click(590,398)
  await until(()=>g.stats.heavy>=prev+1 && h.stats.heavy>0,'both players see match state')
  await sleep(2100)
  await g.shot('first-clock')
  await Promise.all([h.page.keyboard.press('Space'),g.page.keyboard.press('Space')])
  await until(()=>g.stats.heavy>=prev+2,'new turn state on second browser')
  await g.shot('guest-board')
  await resumeTab(h,'organizer-board',true)
  assert.ok(!g.stats.closed&&!h.stats.closed)
  await g.page.close()
  await h.page.close()
  console.log('PASS browser / private invite, reload guest, launch, roll, reload organizer')
}
// Read visible pixels from an ordinary browser screenshot. The guided
// lesson waits for input, so the checks can also run on software WebGL.
async function guided(browser) {
  const h=await open(browser,base,'guided duel')
  const goldButton=async (label,x,y)=>{
    const end=Date.now()+26000
    while(Date.now()<end) {
      if(errors.length)throw Error(errors.join('\n'))
      const frame=await h.page.screenshot({clip:{x,y,width:12,height:8},timeout:20000})
      const amount=await h.page.evaluate(async url=>{
        const image=new Image()
        image.src=url
        await image.decode()
        const context=document.createElement('canvas').getContext('2d')
        context.drawImage(image,0,0)
        const px=context.getImageData(0,0,12,8).data
        let count=0
        for(let j=0;j<px.length;j+=4)if(px[j]>215&&px[j+1]>153&&px[j+1]<233&&px[j+2]<130)count++
        return count
      },'data:image/png;base64,'+frame.toString('base64'))
      if(amount>=65)return
      await sleep(425)
    }
    await h.shot('missing-'+label)
    throw Error('No '+label+' button')
  }
  await h.click(73,405) // How to play
  await goldButton('tutorial',543,69)
  await h.click(638,77)
  await goldButton('roll',751,309)
  await h.page.keyboard.press('Space')
  await goldButton('buy',751,284)
  await h.page.keyboard.press('Space')
  await sleep(2300)
  await goldButton('cut',65,301)
  await h.shot('landlord')
  await h.page.keyboard.press('Space')
  await goldButton('bet',585,286) // Lock bet. A watching landlord can back either side.
  await sleep(1300)
  await h.shot('duel')
  await h.page.keyboard.press('Space')
  await goldButton('start',548,64)
  await h.shot('brief')
  assert.equal(h.stats.sent,0)
  await h.page.close()
  console.log('PASS browser / offline lesson, purchase, temp, locked ticket, briefing')
}
async function practice(browser,i) {
  const h=await open(browser,base,'contest '+i)
  await h.click(151,324) // Practice
  await h.click(140+249*i,266)
  await h.click(286,377) // Private online
  await h.shot('practice-'+i)
  await h.click(578,376)
  await until(()=>h.stats.received>=4,'create practice lobby '+i)
  await sleep(1900)
  await h.shot('course-'+i)
  await h.click(600,395)
  await until(()=>h.stats.heavy>0,'brief '+i)
  await sleep(10600)
  await h.page.keyboard.down('Space')
  await h.page.keyboard.down('KeyD')
  await sleep(1100)
  await h.page.keyboard.up('KeyD')
  await h.page.keyboard.press('KeyF')
  await until(()=>h.stats.sent>28 && h.stats.heavy>28,'network play '+i)
  await h.shot('contest-'+i)
  await h.page.keyboard.up('Space')
  assert.ok(!h.stats.closed)
  await h.page.close()
  console.log('PASS browser / '+['Hostile Takeover','Gem Rush','Two-Seater'][i]+' live input')
}
;(async()=>{
  const opts={executablePath:process.env.CHROMIUM_BIN,args:[
    '--enable-unsafe-swiftshader','--disable-backgrounding-occluded-windows','--disable-renderer-backgrounding','--disable-background-timer-throttling']}
  const browser=await chromium.launch(opts)
  try {
    if(!process.env.PRACTICE_ONLY && !process.argv.includes('--lesson')){
      // Playwright allocates and removes this empty, isolated user data directory.
      const host=await chromium.launchPersistentContext('',{...opts,viewport:{width:800,height:450}})
      try {await party(browser,host)} finally {await host.close()}
    }
    if(process.argv.includes('--lesson') || process.argv.includes('--full'))await guided(browser)
    if(process.argv.includes('--full'))for(let i=0;i<3;i++)await practice(browser,i)
    assert.deepEqual(errors,[])
  } finally {await browser.close()}
})().catch(e=>{console.error(e.message);process.exitCode=1})
