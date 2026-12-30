// Opt-in end-to-end test. Use a private loopback build and an empty test folder.
// Play a whole match through the visible game, then verify a real download.
const {chromium,webkit}=require('playwright')
const {resolve,extname}=require('node:path')
const {mkdirSync,statSync}=require('node:fs')
const assert=require('node:assert/strict')
const base=new URL(process.env.PARTY_ORIGIN || 'http://127.0.0.1:8787/')
assert.equal(base.hostname,'127.0.0.1')
assert(process.env.CAPTURES,'Choose a test output folder')
const out=resolve(process.env.CAPTURES)
mkdirSync(out,{recursive:true})
const kit=process.argv.includes('--webkit')
const metal=process.argv.includes('--metal')
const game=process.argv.includes('--mine')?1:process.argv.includes('--ride')?2:0
const failures=[]
async function run(){
  const b=await (kit?webkit:chromium).launch(kit?{}:{args:[metal?'--use-angle=metal':'--enable-unsafe-swiftshader','--disable-backgrounding-occluded-windows','--disable-renderer-backgrounding','--disable-background-timer-throttling']})
  try{
    const p=await b.newPage({viewport:{width:960,height:540},acceptDownloads:true})
    const shot=id=>p.screenshot({path:resolve(out,id+'.png'),timeout:20000})
    const click=async(x,y)=>{await p.mouse.click(x*0.6,y*0.6);await p.waitForTimeout(920)}
    const state=()=>p.evaluate(()=>window.Party.clipStatus)
    p.on('pageerror',e=>{failures.push(e.message);console.error(e.message)})
    p.on('console',m=>{if(m.type()==='error'){failures.push(m.text());console.error(m.text().slice(0,260))}})
    p.on('websocket',()=>failures.push('unexpected online session'))
    p.on('request',r=>{if(!r.url().startsWith(base.origin+'/')&&!r.url().startsWith('blob:'))failures.push('external request')})
    p.on('console',m=>{if(m.text().includes('Renderer')||m.text().includes('Device #'))console.log(m.text().slice(0,140))})
    await p.goto(base.href)
    await p.waitForSelector('#loading',{state:'detached'})
    await p.waitForTimeout(1800)
    console.log(kit?'WebKit':'Chromium','available format',await p.evaluate(()=>Party.clipFormat()))
    await click(260,646)
    await click(274+game*498,529)
    await click(1120,747)
    await shot('lobby')
    await p.evaluate(()=>{
      window.renderGaps=[]
      let last=0
      const frame=now=>{
        if(last)renderGaps.push(now-last)
        last=now
        if(renderGaps.length<12000)requestAnimationFrame(frame)
      }
      requestAnimationFrame(frame)
    })
    const start=Date.now()
    await click(1187,789)
    await p.waitForTimeout(12000)
    await p.keyboard.down('Space')
    await p.keyboard.down('KeyD')
    await p.waitForTimeout(750)
    await p.keyboard.up('KeyD')
    await p.keyboard.press('KeyF')
    await p.keyboard.press('F8')
    await p.waitForTimeout(1500)
    await shot('playing')
    await p.keyboard.up('Space')
    await p.evaluate(()=>renderGaps.length=0)
    console.log('practice underway')
    await p.waitForTimeout(35500)
    console.log('live paint interval (ms)',await p.evaluate(()=>{
      const v=renderGaps.slice().sort((a,b)=>a-b)
      return {frames:v.length,median:v[Math.floor(v.length/2)],p95:v[Math.floor(v.length*0.95)]}
    }))
    // A software renderer can take longer than wall time to finish. Wait
    // for the gold Play again button, never an engine timer or test hook.
    let results=false
    for(let k=0;k<55;k++){
      const frame=await p.screenshot({clip:{x:434,y:464,width:82,height:9},timeout:12000})
      results=await p.evaluate(async png=>{
        const img=new Image()
        img.src=png
        await img.decode()
        const canvas=document.createElement('canvas')
        const context=canvas.getContext('2d')
        context.drawImage(img,0,0)
        const pixels=context.getImageData(0,0,82,9).data
        let count=0
        for(let n=0;n<pixels.length;n+=4)if(pixels[n]>215&&pixels[n+1]>154&&pixels[n+1]<240&&pixels[n+2]<127)count++
        return count>420
      },'data:image/png;base64,'+frame.toString('base64'))
      if(results||failures.length)break
      await p.waitForTimeout(2050)
    }
    await shot('results')
    console.log('launch to results check',Date.now()-start,'ms')
    assert(results,'practice did not reach play again')
    await click(359,863)
    await p.waitForTimeout(2200)
    await shot('viewer')
    // Only deliberate keeps survive this restart. Export from the reopened
    // collection, never from lingering camera state in the current session.
    await click(1250,56)
    await shot('kept')
    await p.waitForTimeout(2050)
    await p.reload()
    await p.waitForSelector('#loading',{state:'detached'})
    await p.waitForTimeout(1800)
    await shot('reloaded')
    await click(1303,781)
    await click(1032,51)
    await shot('grid')
    await click(231,586)
    await p.waitForTimeout(950)
    await shot('reopened')
    await click(1405,845)
    await p.waitForFunction(()=>['recording','error','cancelled'].includes(Party.clipStatus),null,{timeout:6500}).catch(()=>{})
    await shot('first')
    console.log('first pass',await state())
    assert.equal(await state(),'recording')
    await p.keyboard.press('Escape')
    await p.waitForTimeout(1200)
    assert.equal(await state(),'idle')
    await click(1405,845)
    await p.waitForFunction(()=>['ready','error','cancelled'].includes(Party.clipStatus),null,{timeout:52000})
    assert.equal(await state(),'ready')
    await p.waitForTimeout(1100)
    await shot('ready')
    const [download]=await Promise.all([p.waitForEvent('download',{timeout:15000}),click(1405,845)])
    const suffix=extname(download.suggestedFilename())
    assert(['.webm','.mp4'].includes(suffix))
    const path=resolve(out,'clip'+suffix)
    await download.saveAs(path)
    const size=statSync(path).size
    assert(size>16000 && size<67108864)
    await p.keyboard.press('Escape')
    await p.waitForTimeout(850)
    assert.equal(await state(),'idle')
    const player=await b.newPage()
    await player.setContent('<input type="file"><video muted></video>')
    await player.locator('input').setInputFiles(path)
    await player.evaluate(()=>{
      const video=document.querySelector('video')
      video.src=URL.createObjectURL(document.querySelector('input').files[0])
    })
    await player.waitForFunction(()=>Number.isFinite(document.querySelector('video').duration),null,{timeout:9500})
    const duration=await player.evaluate(()=>{
      const v=document.querySelector('video')
      v.currentTime=v.duration*0.62
      return v.duration
    })
    assert(duration>2&&duration<46)
    await player.waitForFunction(()=>{
      const v=document.querySelector('video')
      return v.readyState>=2&&!v.seeking&&Math.abs(v.currentTime-v.duration*0.62)<0.3
    },null,{timeout:11000})
    console.log('download seek OK, duration',duration,'s')
    // A file can seek normally while containing very few distinct pictures.
    // Inspect the whole recording on a muted player without recording the screen.
    const playback=await player.evaluate(async()=>{
      const v=document.querySelector('video')
      v.currentTime=0
      const sample=()=>v.getVideoPlaybackQuality?.()
      const before=sample()
      await new Promise((resolve,reject)=>{
        const stop=setTimeout(()=>reject(new Error('playback stalled')),55000)
        v.onended=()=>{clearTimeout(stop);resolve()}
        v.onerror=()=>reject(new Error('video failed to play'))
        v.play().catch(reject)
      })
      const after=sample()
      if(!before||!after)return null
      return {frames:after.totalVideoFrames-before.totalVideoFrames,dropped:after.droppedVideoFrames-before.droppedVideoFrames}
    })
    console.log('full playback',playback)
    assert.deepEqual(failures,[])
    console.log('PASS browser clip / practice, keep, reload, review, cancel, download and seek',suffix,size,'bytes')
  }finally{await b.close()}
}
run().catch(e=>{console.error(e);process.exitCode=1})
