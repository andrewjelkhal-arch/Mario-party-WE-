// Verify the optional offline audit and the evidence exposed by its controls.
const {chromium,webkit}=require('playwright')
const {pathToFileURL}=require('node:url')
const {existsSync,readFileSync}=require('node:fs')
const {resolve}=require('node:path')
const assert=require('node:assert/strict')
const file=pathToFileURL(resolve(process.argv[2])).href
const data=readFileSync('qa/opportunities.csv','utf8').trim().split(/\r?\n/).slice(1).map(l=>l.split(','))
const sizes=[1440,1080,920,768,544,390,320]
const durations=readFileSync('qa/clock-stress.csv','utf8').trim().split(/\r?\n/).slice(1).map(line=>Number(line.split(',')[3]))
assert.equal(durations.length,192)
const longest=Math.max(...durations)

async function check(engine){
  const errors=[]
  const browser=await engine.launch()
  try{
    const p=await browser.newPage({viewport:{width:1220,height:900}})
    p.on('pageerror',e=>errors.push(e.message))
    p.on('request',req=>{if(!/^(file:|data:|blob:null\/)/.test(req.url()))errors.push(req.url().slice(0,100))})
    await p.goto(file,{waitUntil:'domcontentloaded'})
    await p.evaluate(()=>{document.querySelector('video').muted=true;return document.fonts.ready})
    const links=await p.locator('a').evaluateAll(els=>els.map(el=>el.href))
    for(const link of links)assert.ok(existsSync(new URL(link)),link)
    if(process.env.CAPTURES)await p.screenshot({path:resolve(process.env.CAPTURES,'review-'+engine.name()+'.png')})
    for(const seats of ['4','6','8'])for(const duo of ['0','1']){
      for(const [k,v] of [['seats',seats],['duo',duo]])await p.click('[data-'+k+'="'+v+'"]')
      const lookup=policy=>data.find(d=>d[0]===seats&&d[1]===duo&&d[4]===policy)
      const row=lookup('current'),total=Number(seats)*Number(row[3])
      for(const [k,v] of [['#missed',row[5]],['#empty',row[6]],['#paid',row[7]],['#later',row[8]],['#oldPct',(100*Number(lookup('before')[5])/total).toFixed(1)+'%'],['#newPct',(100*Number(row[5])/total).toFixed(1)+'%']]){
        assert.equal(await p.textContent(k),v,seats+' '+duo+' '+k)
      }
      const format=n=>Number(n).toLocaleString('en-US')
      const average=(Number(row[12])/Number(row[10])).toFixed(2)
      assert.equal(await p.textContent('#wait'),'The tradeoff is waiting. Of '+format(row[9])+' featured duels, '+format(row[10])+' were held for an average of '+average+' board turns.')
      const ratio=await p.evaluate(()=>document.querySelector('#newBar').getBoundingClientRect().width/document.querySelector('.rail').getBoundingClientRect().width)
      assert.ok(Math.abs(ratio-4*Number(row[5])/total)<.002)
    }
    assert.equal(await p.textContent('#longest'),Math.floor(longest/60)+'m '+String(longest%60).padStart(2,'0')+'s')
    await p.click('#numbers summary')
    await p.click('figure summary')
    for(const width of sizes){
      await p.setViewportSize({width,height:870})
      const spill=await p.evaluate(()=>[...document.querySelectorAll('body,nav,main,article,figure,header,footer,button,section,.side,.choices,.bars')].filter(x=>x.clientWidth+1<x.scrollWidth).map(x=>x.tagName))
      assert.deepEqual(spill,[],'page overflow '+width+' '+spill)
      if(width===390&&process.env.CAPTURES){
        await p.evaluate(()=>window.scrollTo(0,0))
        await p.screenshot({path:resolve(process.env.CAPTURES,'review-mobile-'+engine.name()+'.png')})
      }
    }
    const playable=await p.evaluate(()=>Boolean(document.querySelector('video').canPlayType('video/mp4; codecs="avc1.64002a, mp4a.40.2"')))
    for(const [video,sec] of [['Gameplay',44.2],['Highlights',28.233],['Gameplay',44.2]]){
      const local=video+'.mp4'
      await p.locator('[data-film="'+local+'"]').click()
      assert.equal(await p.getAttribute('#direct','href'),local)
      if(playable){
        await p.waitForFunction(n=>document.querySelector('video').currentTime>0&&Math.abs(document.querySelector('video').duration-n)<.09,sec,{timeout:13000})
        await p.evaluate(()=>document.querySelector('video').pause())
        const shots=p.locator('[data-at]:visible')
        assert.equal(await shots.count(),video==='Gameplay'?4:3)
        const cues=await p.evaluate(()=>Array.from(document.querySelector('video').textTracks).filter(t=>['captions','subtitles'].includes(t.kind)).length)
        assert.equal(cues,video==='Gameplay'?1:0,'announcer tracks for '+video)
        if(cues)await p.evaluate(()=>{
          Array.from(document.querySelector('video').textTracks).find(t=>['captions','subtitles'].includes(t.kind)).mode='showing'
        })
        for(let i=0;i<await shots.count();i++){
          const shot=shots.nth(i)
          const at=Number(await shot.getAttribute('data-at'))
          await shot.click()
          await p.waitForFunction(t=>{
            const v=document.querySelector('video')
            return v.readyState>=2&&!v.seeking&&!v.paused&&v.currentTime>=t&&v.currentTime<t+1.6
          },at,{timeout:7000})
          await p.evaluate(()=>document.querySelector('video').pause())
          if(i===0&&cues){
            // An in-band mov_text cue may only arrive after the first decoded packet.
            await p.evaluate(()=>{document.querySelector('video').currentTime=.8})
            await p.waitForFunction(()=>Array.from(document.querySelector('video').textTracks)
              .some(t=>t.activeCues?.length>0&&t.activeCues[0].text?.includes('Bullion Bay')),{},{timeout:3500}).catch(async err=>{
              console.error(await p.evaluate(()=>Array.from(document.querySelector('video').textTracks)
                .map(t=>[t.kind,t.mode,t.activeCues?.length,t.cues?.[0]?.text,document.querySelector('video').currentTime])))
              throw err
            })
          }
        }
      }
    }
    assert.deepEqual(errors,[])
    console.log(engine.name(),'PASS six data comparisons, seven widths, local links, chapters, captions, MP4 playback',playable)
  }finally{await browser.close()}
}
;(async()=>{for(let engine of [chromium,webkit])await check(engine)})().catch(e=>{console.error(e);process.exitCode=1})
