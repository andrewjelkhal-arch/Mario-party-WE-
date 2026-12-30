// Exercise every HTML overlay independently of the WebAssembly download.
const {chromium,webkit}=require('playwright')
const {readFileSync}=require('node:fs')
const assert=require('node:assert/strict')
const html=readFileSync('game/web/start.html','utf8')
  .replace('<script src="$GODOT_URL"></script>',`<script>
    class Engine{
      static getMissingFeatures(){return []}
      startGame({onProgress}){
        onProgress(23,91)
        return new Promise((ok,fail)=>{window.ready=ok;window.fail=fail})
      }
    }
  </script>`)
  .replace('src="index.icon.png"','src="data:image/svg+xml,%3Csvg xmlns=\'http://www.w3.org/2000/svg\' width=\'3\' height=\'3\'/%3E"')
  .replace('$GODOT_HEAD_INCLUDE','').replace('$GODOT_CONFIG','{}').replace('$GODOT_THREADS_ENABLED','false')

async function check(engine){
  const browser=await engine.launch()
  const errors=[]
  const layout=[[320,460],[320,568],[360,640],[375,667],[430,932],[768,1024],[568,240],[640,280],[667,310],[720,320],[844,390],[932,430],[1280,720]]
  try{
    const p=await browser.newPage({isMobile:true,hasTouch:true})
    p.on('pageerror',e=>errors.push(e.message))
    await p.setContent(html)
    async function size(host,targets){
      for(const [width,height] of layout){
        await p.setViewportSize({width,height})
        await p.evaluate(()=>new Promise(ok=>requestAnimationFrame(()=>requestAnimationFrame(ok))))
        const bad=await p.evaluate(([host,targets])=>{
          const win=document.querySelector(host)
          const b=win.getBoundingClientRect()
          const problems=[]
          if(b.left<0||b.top<0||b.right>innerWidth+1||b.bottom>innerHeight+1)problems.push('outer')
          if(win.scrollWidth>win.clientWidth+1||win.scrollHeight>win.clientHeight+1)problems.push('overflow')
          for(const el of win.querySelectorAll(targets)){
            const r=el.getBoundingClientRect()
            if(r.width&&(r.left<b.left||r.right>b.right+1||r.top<b.top||r.bottom>b.bottom+1))problems.push(el.id||el.tagName)
          }
          return problems
        },[host,targets])
        if(bad.length)errors.push(host+' '+width+'×'+height+' '+bad)
      }
    }
    if(!await p.evaluate(()=>document.querySelector('#loading progress').value===23&&document.querySelector('#clip-progress').value===0))errors.push('download meter')
    await size('#loading','img,h1,progress,p,small')
    await p.evaluate(()=>ready())
    await p.evaluate(()=>Party.ask())
    await size('#paste-invite','input,h2,p,button')
    for(const [width,height,space,offset] of [[320,568,188,40],[390,844,362,139],[568,320,80,113],[844,390,144,0],[932,430,200,170]]){
      await p.setViewportSize({width,height})
      const bad=await p.evaluate(([space,offset])=>{
        const view=visualViewport
        Object.defineProperties(view,{height:{configurable:true,value:space},offsetTop:{configurable:true,value:offset}})
        view.dispatchEvent(new Event('resize'))
        const failed=[...document.querySelectorAll('dialog input,dialog button')].filter(el=>{
          const b=el.getBoundingClientRect()
          return b.width<32||b.height<38||b.top<offset||b.bottom>offset+space||b.left<0||b.right>innerWidth
        }).map(el=>el.id)
        delete view.height
        delete view.offsetTop
        view.dispatchEvent(new Event('resize'))
        return failed
      },[space,offset])
      if(bad.length)errors.push('keyboard '+space+' '+bad)
    }
    const input=p.locator('#private-key')
    await input.fill('A1B2C3D4')
    await input.press('Escape')
    assert.equal(await input.inputValue(),'')
    await p.evaluate(()=>{document.querySelector('#clip-status').hidden=false})
    await size('#clip-status','span,progress,button')
    await p.reload()
    await p.setContent(html)
    await p.evaluate(()=>fail('test load failure'))
    await p.waitForFunction(()=>document.getElementById('status').textContent.includes('Could not'))
    if(await p.locator('#loading progress').count())errors.push('error meter')
    assert.ok(await p.locator('#retry').isVisible())
    await size('#loading','h1,img,p,small,button')
    await p.reload()
    await p.setContent(html.replace('getMissingFeatures(){return []}',"getMissingFeatures(){return ['WebGL 2']}"))
    assert.ok((await p.locator('#loading small').innerText()).includes('WebGL 2'))
    assert.ok(!await p.locator('#retry').isVisible())
    // A controller can be paired while a browser withholds the Gamepad API.
    // An available API with no currently visible pads must stay eligible.
    for(const [value,blocked] of [['undefined',true],['()=>{throw new Error("blocked")}',true],
        ['()=>[]',false],['()=>[null,{connected:true}]',false]]){
      await p.reload()
      await p.setContent(html.replace('let padBlocked=false;',
        "Object.defineProperty(navigator,'getGamepads',{value:"+value+"});let padBlocked=false;"))
      assert.equal(await p.evaluate(()=>Party.padBlocked),blocked)
      assert.equal((await p.locator('#input-hint').innerText()).includes('HTTPS'),blocked)
    }
    console.log(engine.name(),errors.length?errors:'PASS '+layout.length+' sizes, startup, invite, replay, failure & gamepad access')
    assert.deepStrictEqual(errors,[])
  }finally{await browser.close()}
}
;(async()=>{for(const engine of [chromium,webkit])await check(engine)})().catch(e=>{console.error(e.message);process.exitCode=1})
