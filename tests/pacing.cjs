// Independent, local Playwright check against the published CSV summaries.
const {chromium,webkit}=require('playwright')
const assert=require('node:assert/strict')
const {resolve}=require('node:path')
const {pathToFileURL}=require('node:url')
const {readFileSync}=require('node:fs')

const profiles={'Bot clocks':'bot','2 / 5 / 7':'quick','3 / 6 / 8':'regular','4 / 7 / 10':'slow','6 / 10 / 10':'max','30 / 30 / 30':'limit'}
const report=readFileSync(resolve(__dirname,'../qa/pacing.md'),'utf8')
const ref=report.split('\n').filter(line=>/^\| [2-8] /.test(line))
const stress=report.split('\n').filter(line=>/^\| (FFA|Duos) \|/.test(line)).flatMap(line=>line.split('|').slice(3,5).map(c=>c.trim()))
const excess=Number(report.match(/Auto roll on every device brings that figure to (\d+)\./)[1])
const file=pathToFileURL(resolve(process.argv[2]||'design/pacing.html')).href
const problems=[]
async function audit(engine){
  const browser=await engine.launch()
  try{
    const page=await browser.newPage()
    page.on('pageerror',e=>problems.push(e.message))
    page.on('console',m=>{if(m.type()==='error')problems.push(m.text())})
    page.on('request',r=>{if(r.url()!==file)problems.push('Unexpected request')})
    await page.goto(file)
    assert.equal(await page.locator('#mode option').count(),10)
    assert.equal(await page.locator('.bar').count(),48)
    assert.equal(stress.length,4)
    assert.deepEqual((await page.innerText('#stress')).match(/\d+:\d+/g),stress)
    for(const width of [1320,1040,812,768,512,390,320]){
      await page.setViewportSize({width,height:900})
      assert.equal(await page.evaluate(()=>document.body.scrollWidth<=innerWidth),true,'width '+width)
      assert.equal(await page.evaluate(()=>[...document.querySelectorAll('aside,.bar,#stats article,.segment')].every(e=>e.scrollWidth<=e.clientWidth+1)),true,'content at '+width)
      if(process.env.CAPTURES&&[1320,390].includes(width))await page.screenshot({path:resolve(process.env.CAPTURES,'timing-'+width+'.png'),fullPage:true})
    }
    await page.setViewportSize({width:1280,height:800})
    const bars=page.locator('#bars')
    await bars.press('End')
    assert.equal(await bars.getAttribute('aria-valuenow'),'48')
    await bars.press('Home')
    await bars.press('ArrowRight')
    assert.equal(await bars.getAttribute('aria-valuenow'),'2')
    let count=0
    for(const line of ref){
      const [,table,profile,size,mean,p95,max,over]=line.split('|').map(s=>s.trim())
      const key=table[0]+'-'+(table.includes('Duos')?1:0)
      const button=profiles[profile]||'slow'
      await page.selectOption('#mode',key)
      await page.locator('[data-profile='+button+']').evaluate(b=>b.click())
      if(profile==='Auto / 7 / 10')await page.locator('#roll').press('Home')
      const result=await page.locator('#stats strong').allTextContents()
      assert.deepEqual(result,[mean,p95,max,over+' / '+size],line+' / '+result.join(', '))
      const barsOk=await page.evaluate(()=>{
        const plot=document.querySelector('#bars').getBoundingClientRect()
        let prev=0
        for(const b of document.querySelectorAll('.bar')){
          const from=b.firstElementChild.getBoundingClientRect().bottom
          const to=b.lastElementChild.getBoundingClientRect().top
          if(Math.abs(from-plot.bottom)>.1||to<plot.top-.1||from-to<prev-.1)return false
          prev=from-to
        }
        return true
      })
      assert.ok(barsOk,'all bars start at zero and grow upward in duration order')
      count++
    }
    assert.equal(count,70)
    let extra=0
    for(const key of ['8-0','8-1']){
      await page.selectOption('#mode',key)
      await page.locator('[data-profile=slow]').click()
      await page.check('#fast')
      assert.equal(await page.locator('#roll').isDisabled(),true)
      extra+=parseInt((await page.locator('#stats strong').allTextContents()).at(-1))
    }
    assert.equal(extra,excess)
    await page.locator('[data-profile=bot]').click()
    assert.equal(await page.locator('#bets').isDisabled(),true)
    assert.deepEqual(problems,[])
    console.log(engine.name(),'PASS all 70 profiles, 7 widths, stress rows, counterfactual, keyboard navigation, offline')
  }finally{await browser.close()}
}
;(async()=>{
  await audit(chromium)
  if(process.env.BOTH)await audit(webkit)
})().catch(e=>{console.error(e);process.exitCode=1})
