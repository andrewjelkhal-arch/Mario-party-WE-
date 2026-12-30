// Playwright, private local service. No alternate controls or test endpoints
// in the game. Verify what the player actually sees in rendered pixels.
const {chromium,webkit}=require('playwright')
const {resolve}=require('node:path')
const {mkdirSync}=require('node:fs')
const assert=require('node:assert/strict')
const origin=new URL(process.env.PARTY_ORIGIN||'http://127.0.0.1:8787/').origin
assert.equal(new URL(origin).hostname,'127.0.0.1')
const flags=process.argv.slice(2)
const engine=flags.includes('webkit')?webkit:chromium
const mouse=flags.includes('mouse')
const label=mouse?'mouse':engine===webkit?'webkit':'touch'
const gameIds=flags.filter(f=>/^[012]$/.test(f)).map(Number)
const captures=process.env.CAPTURES
if(captures)mkdirSync(captures,{recursive:true})
const landscape={width:844,height:390},portrait={width:390,height:844}
const errors=[]

// A landscape canvas must not hold the *layout* viewport open after rotation.
// CSS screenshots alone won't catch an extra 4.7 times as many rendered pixels.
async function viewportCheck(p,{width,height}){
  const m=await p.evaluate(()=>{
    const box=s=>document.querySelector('#rotate '+s).getBoundingClientRect()
    const canvas=document.getElementById('canvas')
    const above=box('.above'),below=box('.below'),city=box('.city')
    return {
      w:innerWidth,h:innerHeight,scale:visualViewport.scale,dpr:devicePixelRatio,
      px:[canvas.width,canvas.height],shown:above.height>0,
      a:above.bottom,b:below.top,fit:box('.phone').top>=-1&&box('.above span').bottom<=above.bottom+1&&
        box('.below span').bottom<=(city.height?city.top:below.bottom)+1
    }
  })
  const diag=JSON.stringify(m)
  assert.deepStrictEqual([m.w,m.h],[width,height],diag)
  assert.ok(Math.abs(m.scale-1)<.01,diag)
  assert.deepStrictEqual(m.px,[Math.round(width*m.dpr),Math.round(height*m.dpr)],diag)
  assert.strictEqual(m.shown,width*5<=height*4,diag)
  if(m.shown)assert.ok(m.fit&&m.a<=height/2-width*9/32+.6&&m.b>=height/2+width*9/32-.6,diag)
}


async function practice(browser,g){
  const p=await browser.newPage({viewport:landscape,isMobile:!mouse,hasTouch:!mouse,deviceScaleFactor:flags.includes('retina')?2:1})
  const cdp=engine===chromium&&!mouse?await p.context().newCDPSession(p):null
  let links=0,heavy=0,sent=0
  p.on('pageerror',e=>errors.push(e.message))
  p.on('console',m=>{if(m.type()==='error')errors.push(m.text().slice(0,180))})
  p.on('websocket',ws=>{
    links++
    ws.on('framereceived',m=>{if(m.payload.length>240)heavy++})
    ws.on('framesent',()=>sent++)
  })
  const wait=ms=>p.waitForTimeout(ms)
  const until=async(f,what)=>{
    for(let k=0;k<100&&!f();k++)await wait(150)
    assert.deepEqual(errors,[])
    assert.ok(f(),what)
  }
  const point=(x,y)=>{
    const {width,height}=p.viewportSize(),s=Math.min(width/1600,height/900)
    return {x:Math.round(width/2+(x-800)*s),y:Math.round(height/2+(y-450)*s)}
  }
  const shot=async(name,inspect=false)=>{
    const path=captures?resolve(captures,label+g+'-'+name+'.png'):undefined
    if(path||inspect){
      const png=await p.screenshot({path,scale:'css'})
      if(!inspect)return
      return p.evaluate(async({data,spots})=>{
        const bytes=Uint8Array.from(atob(data),x=>x.charCodeAt(0))
        const pic=await createImageBitmap(new Blob([bytes],{type:'image/png'}))
        const canvas=document.createElement('canvas')
        canvas.width=pic.width;canvas.height=pic.height
        const ctx=canvas.getContext('2d')
        ctx.drawImage(pic,0,0)
        const rgb=spots.map(({x,y})=>Array.from(ctx.getImageData(x,y,1,1).data).slice(0,3))
        pic.close()
        return rgb
      },{data:png.toString('base64'),spots:[point(1278,775),point(1440,690)]})
    }
  }
  const tap=async(x,y)=>{
    const a=point(x,y)
    if(mouse)await p.mouse.click(a.x,a.y)
    else await p.touchscreen.tap(a.x,a.y)
    await wait(680)
  }
  const touch=async(type,...points)=>cdp.send('Input.dispatchTouchEvent',{type:'touch'+type,touchPoints:points.map(([x,y,id])=>({...point(x,y),id}))})
  try{
    await p.goto(origin)
    await p.waitForSelector('#loading',{state:'detached',timeout:45000})
    await wait(2250)
    if(g===0&&!mouse&&flags.includes('sizes')){
      const sizes=[[390,844],[844,390],[390,844],[360,640],[804,1024],[430,932],[320,460],[1080,640],[720,320],[844,390]]
      for(const [width,height] of sizes){
        await p.setViewportSize({width,height})
        await wait(750)
        await viewportCheck(p,{width,height})
      }
      console.log('PASS',sizes.length,'mobile viewport transitions')
    }
    await tap(271,648)
    await tap(266+g*498,530)
    await tap(572,754)
    if(mouse)await tap(1150,521)
    await shot('setup')
    await tap(1156,752)
    await until(()=>links>0,'open private room')
    await wait(2900)
    await shot('lobby')
    await tap(1200,790)
    await until(()=>heavy>0,'start practice')
    await wait(10300)
    await shot('start')
    const a=point(g===1?530:995,408)
    if(mouse){
      await p.mouse.move(a.x,a.y)
      await p.mouse.down()
      await p.mouse.down({button:'right'})
    }else if(cdp){
      await touch('Start',[156,737,2])
      await touch('Move',[228,733,2])
      await touch('Start',[228,733,2],[1326,779,3],[1486,696,4])
    }else{
      await tap(119,715)
      await tap(1326,779)
      await tap(1486,696)
    }
    await wait(490)
    const shades=await shot('held',!!cdp)
    if(cdp){
      await touch('End')
      assert.ok(shades[0][0]>190 && shades[0][1]>125,'A pressed '+shades)
      assert.ok(shades[1][1]>160 && shades[1][2]>130,'B pressed '+shades)
    }
    if(mouse){
      await p.mouse.up()
      await p.mouse.up({button:'right'})
    }
    await until(()=>sent>32 && heavy>28,'transmit inputs')
    if(!mouse){
      if(cdp)await touch('Start',[1326,779,11])
      await p.setViewportSize(portrait)
      await wait(700)
      await viewportCheck(p,portrait)
      await shot('portrait')
      assert.ok(await p.locator('#rotate').isVisible(),'rotate hint in portrait')
      await p.setViewportSize(landscape)
      await wait(1200)
      await viewportCheck(p,landscape)
      const clear=await shot('rotated',!!cdp)
      if(cdp){
        await touch('End')
        assert.ok(clear[0][0]<100 && clear[1][1]<125,'release after rotate '+clear)
      }
    }
    await tap(313,46)
    await shot('mark')
    const old=heavy,before=sent
    await p.reload()
    await p.waitForSelector('#loading',{state:'detached',timeout:40000})
    await until(()=>links===2 && heavy>old+8 && sent>before+8,'resume live')
    await shot('resume')
    assert.deepEqual(errors,[])
    console.log('PASS',label,g,links,'connections',sent,'inputs and commands',heavy,'state packets')
  }finally{await p.close()}
}
;(async()=>{
  const browser=await engine.launch(engine===webkit?{}:{args:['--use-angle=metal','--disable-renderer-backgrounding']})
  try{for(const g of gameIds.length?gameIds:[0,1,2])await practice(browser,g)}
  finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
