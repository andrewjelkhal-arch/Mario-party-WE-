// Run a real exported game in an isolated, touch-capable browser. Simulate
// only the Gamepad API. All assertions read pixels from the player view.
const {chromium,webkit}=require('playwright')
const assert=require('node:assert/strict')
const {resolve}=require('node:path')
const {mkdirSync,readFileSync}=require('node:fs')
const {createServer}=require('node:http')
const captures=process.env.CAPTURES
if(captures)mkdirSync(captures,{recursive:true})

async function check(engine,origin){
  const browser=await engine.launch()
  const width=1024,height=768,errors=[]
  const point=(x,y)=>[x*width/1600,(height-900*width/1600)/2+y*width/1600].map(Math.round)
  const page=await browser.newPage({viewport:{width,height},isMobile:true,hasTouch:true})
  const shot=async name=>page.screenshot({scale:'css',
    path:captures?resolve(captures,engine.name()+'-'+name+'.png'):undefined})
  try{
    page.on('pageerror',e=>errors.push(e.message))
    page.on('console',m=>{if(m.type()==='error')errors.push(m.text().slice(0,160))})
    await page.addInitScript(()=>{
      const pads=[]
      Object.defineProperty(navigator,'getGamepads',{value:()=>pads.slice()})
      window.player=(kind,index=0,value=0)=>{
        const pad=pads[index]
        if(kind==='add'||kind==='remove'){
          const gamepad=kind==='add'?{connected:true,id:'QA Pad',index,mapping:'standard',
            axes:[0,0,0,0],buttons:Array.from({length:17},()=>({pressed:false,value:0}))}:pad
          gamepad.connected=kind==='add'
          pads[index]=gamepad.connected?gamepad:null
          const event=new Event(gamepad.connected?'gamepadconnected':'gamepaddisconnected')
          Object.defineProperty(event,'gamepad',{value:gamepad})
          dispatchEvent(event)
        }else if(kind==='stick')pad.axes[0]=value
        else pad.buttons[kind]={pressed:Boolean(value),value}
      }
    })
    const wait=async ms=>page.waitForTimeout(ms)
    const tap=async(x,y)=>{await page.touchscreen.tap(...point(x,y));await wait(550)}
    const pad=async(...args)=>{
      await page.evaluate(args=>window.player(...args),args)
      await wait(330)
    }
    const press=async(button,id=0)=>{await pad(button,id,1);await pad(button,id,0)}
    const state=async(name,connected,ready)=>{
      const png=await shot(name)
      const colors=await page.evaluate(async({base64,points})=>{
        const bytes=Uint8Array.from(atob(base64),c=>c.charCodeAt(0))
        const pic=await createImageBitmap(new Blob([bytes],{type:'image/png'}))
        const canvas=document.createElement('canvas')
        canvas.width=pic.width
        canvas.height=pic.height
        const ctx=canvas.getContext('2d')
        ctx.drawImage(pic,0,0)
        const result=points.map(([x,y])=>Array.from(ctx.getImageData(x,y,1,1).data).slice(0,3))
        pic.close()
        return result
      },{base64:png.toString('base64'),points:[point(738,272),point(1073,272),point(1293,80)]})
      const green=([r,g,b])=>r<130&&g>170&&b>140
      const gold=([r,g,b])=>r>200&&g>145&&b<142
      const label=engine.name()+' '+name+' '+JSON.stringify(colors)
      assert.ok(gold(colors[2]),'missing Done button '+label)
      assert.equal(green(colors[0]),connected,'connected '+label)
      assert.equal(green(colors[1]),ready,'ready '+label)
      if(!ready)assert.ok(gold(colors[1]),'empty '+label)
    }
    await page.goto(origin)
    await page.waitForSelector('#loading',{state:'detached',timeout:45000})
    await wait(1400)
    assert.equal(await page.evaluate(()=>Party.padBlocked),false)
    await tap(310,806)
    await tap(1210,74)
    await tap(982,78)
    await state('empty',false,false)
    await pad('add',0)
    await state('paired',true,false)
    await pad('stick',0,.91)
    await pad('stick',0,0)
    await press(0)
    await press(1)
    await state('ready',true,true)
    await pad('add',2)
    await press(0,2)
    await press(1,2)
    await state('second',true,false)
    await press(14,2)
    await state('dpad',true,true)
    await pad('remove',2)
    await pad('remove',0)
    await state('unpaired',false,false)
    await tap(1410,80)
    await shot('back')
    assert.deepEqual(errors,[])
    console.log('PASS',engine.name(),'touch, gamepad pairing, stick, A, B, D-pad, separate pads and disconnect')
  }catch(error){
    console.error(engine.name(),errors.slice(0,3))
    throw error
  }finally{await browser.close()}
}
;(async()=>{
  // Serve only the exported assets over loopback, including audio worklets.
  const types={js:'text/javascript',html:'text/html',png:'image/png',wasm:'application/wasm',pck:'application/octet-stream'}
  const server=createServer((req,res)=>{
    const name=req.url.split('?')[0].slice(1)||'index.html'
    try{
      if(!/^index[.a-z-]+$/.test(name))throw Error('Unknown asset')
      const data=readFileSync(resolve('build/Web',name))
      res.writeHead(200,{'Content-Type':types[name.split('.').at(-1)],'Content-Length':data.length})
      res.end(data)
    }catch{res.writeHead(404);res.end()}
  })
  await new Promise(ok=>server.listen(0,'127.0.0.1',ok))
  try{
    for(const engine of [chromium,webkit])await check(engine,'http://127.0.0.1:'+server.address().port+'/')
  }finally{server.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
