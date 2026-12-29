// Optional Chromium check for the packaged offline field guide.
const {chromium}=require('playwright')
const assert=require('node:assert/strict')
const {pathToFileURL}=require('node:url')
const {existsSync}=require('node:fs')
const {resolve}=require('node:path')
;(async()=>{
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM_BIN})
  try {
    const page=await browser.newPage()
    const errors=[]
    page.on('pageerror',err=>errors.push(err.message))
    page.on('console',m=>{if(m.type()==='error')errors.push(m.text())})
    page.on('request',req=>{if(!['file:','data:'].includes(new URL(req.url()).protocol))errors.push('Network access')})
    const file=resolve(process.argv[2]||'design/start.html')
    await page.goto(pathToFileURL(file).href)
    await page.evaluate(()=>document.fonts.ready)
    assert.equal(await page.evaluate(()=>[...document.images].filter(im=>im.complete&&im.naturalWidth).length),4)
    for(const link of await page.locator('a').evaluateAll(as=>as.map(e=>e.href))){
      assert.ok(existsSync(new URL(link)),link)
    }
    for(const width of [1390,1024,768,620,390,320]){
      await page.setViewportSize({width,height:900})
      if(process.env.CAPTURES && [1390,390].includes(width)){
        await page.screenshot({path:resolve(process.env.CAPTURES,'guide-'+width+'.png')})
      }
      await page.evaluate(()=>{for (const d of document.querySelectorAll('details'))d.open=true})
      const spill=await page.evaluate(()=>[...document.querySelectorAll('body,nav,article,table,details,header')].filter(e=>e.scrollWidth>e.clientWidth+1).map(e=>e.tagName))
      assert.deepEqual(spill,[],'overflow at '+width+' '+spill)
    }
    await page.locator('nav a').last().click()
    await page.waitForSelector('#slots')
    assert.deepEqual(errors,[])
    console.log('PASS guide / images, links, controls, six viewport sizes, offline scorecard')
  } finally {
    await browser.close()
  }
})().catch(e=>{console.error(e);process.exitCode=1})
