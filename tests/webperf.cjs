// Private browser diagnostic. Render the same practice layout with and without
// Metal and print the draw load and percentiles, without changing the rules.
const {chromium,webkit}=require('playwright')
const {mkdirSync}=require('node:fs')
const {resolve}=require('node:path')
const assert=require('node:assert/strict')
const url=new URL(process.env.PARTY_ORIGIN||'http://127.0.0.1:8787/')
assert.equal(url.hostname,'127.0.0.1')
const flags=process.argv.slice(2)
const width=flags.includes('hd')?1920:960
const scenes=flags.filter(x=>/^[012b]$/.test(x))
const out=process.env.CAPTURES
if(out)mkdirSync(out,{recursive:true})
const errors=[]
const engine=flags.includes('webkit')?webkit:chromium
const mode=engine===webkit?'webkit':flags.includes('metal')?'metal':'swiftshader'
async function run(){
  const opts=mode==='webkit'?{}:{args:[mode==='metal'?'--use-angle=metal':'--enable-unsafe-swiftshader','--disable-backgrounding-occluded-windows','--disable-renderer-backgrounding','--disable-background-timer-throttling']}
  const browser=await engine.launch(opts)
  try{
    for(const g of (scenes.length?scenes:['0','1','2'])){
      const p=await browser.newPage({viewport:{width,height:width*9/16}})
      p.on('pageerror',e=>errors.push(e.message))
      p.on('console',m=>{
        if(m.type()==='error')errors.push(m.text().slice(0,170))
        if(m.text().includes('Renderer')||m.text().includes('Device #'))console.log(m.text().slice(0,140))
      })
      const click=async (x,y)=>{await p.mouse.click(x*width/1600,y*width/1600);await p.waitForTimeout(1150)}
      await p.addInitScript(()=>{
        const proto=WebGL2RenderingContext.prototype
        const history=[]
        const sizes=new Set()
        const viewport=proto.viewport
        proto.viewport=function(...args){
          sizes.add(args.slice(-2).join('x'))
          return viewport.apply(this,args)
        }
        window.sizes=sizes
        let draws=0,tris=0,last=0
        for(const name of ['drawElements','drawElementsInstanced','drawArrays','drawArraysInstanced']){
          const raw=proto[name]
          const count=name.startsWith('drawElements')?1:2
          const multi=name.endsWith('Instanced')
          proto[name]=function(...args){
            if(args[0]===4)tris+=args[count]*(multi?args.at(-1):1)/3
            draws++
            return raw.apply(this,args)
          }
        }
        function measure(t){
          if(draws>0){
            if(last)history.push([t-last,draws,tris])
            draws=tris=0
            last=t
          }
          if(history.length<6000)requestAnimationFrame(measure)
        }
        requestAnimationFrame(measure)
        window.measurements=()=>{
          const rows=history.splice(0)
          const data=rows.map(r=>r[0]).sort((a,b)=>a-b)
          const frame=rows.map(r=>r.slice(1)).sort((a,b)=>a[1]-b[1])
          const mean=data.reduce((a,b)=>a+b,0)/data.length
          const [draws,tris]=frame[Math.floor(frame.length*.5)]||[0,0]
          return [rows.length,draws,Math.round(tris),Math.round(data[Math.floor(data.length*.5)]),Math.round(data[Math.floor(data.length*.95)]),+(1000/mean).toFixed(2)]
        }
      })
      await p.goto(url.href)
      await p.waitForSelector('#loading',{state:'detached',timeout:45000})
      await p.waitForTimeout(2200)
      // A requested backend may silently fall back. Print only the class.
      const actual=await p.evaluate(()=>{
        const gl=document.querySelector('#canvas').getContext('webgl2')
        const info=gl.getExtension('WEBGL_debug_renderer_info')
        const name=gl.getParameter(info?info.UNMASKED_RENDERER_WEBGL:gl.RENDERER)
        return /swiftshader|llvmpipe|software/i.test(name)?'software':/metal|apple/i.test(name)?'apple-gpu':'unidentified'
      })
      console.log('BACKEND',mode,actual)
      if(g==='b')await click(260,424)
      else{
        await click(250,646)
        await click(265+Number(g)*498,530)
      }
      await click(1124,747)
      await p.evaluate(()=>measurements())
      await p.waitForTimeout(2600)
      console.log('LOBBY',mode,g,await p.evaluate(()=>measurements()))
      await click(1185,792)
      await p.waitForTimeout(g==='b'?5300:13000)
      await p.evaluate(()=>{measurements();sizes.clear()})
      await p.waitForTimeout(g==='b'?7600:10500)
      const stats=await p.evaluate(()=>measurements())
      console.log(['LIVE',mode,g,...stats,width].join(','))
      console.log('TARGETS',await p.evaluate(()=>[...sizes].slice(0,8).join(' ')))
      if(out)await p.screenshot({path:resolve(out,mode+g+'.png'),timeout:22000})
      assert(stats[0]>8&&stats[2]>9500)
      assert.deepEqual(errors,[])
      await p.close()
    }
  }finally{await browser.close()}
}
run().catch(e=>{console.error(e);process.exitCode=1})
