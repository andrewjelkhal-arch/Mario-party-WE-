const { chromium,webkit }=require("playwright")
const assert=require("node:assert/strict")
const {pathToFileURL}=require("url")
const path=require("path")
const fs=require("fs")
// Optional. Run with Playwright installed in a separate dev checkout.
;(async()=>{
const bin=process.env.CHROMIUM_BIN
const useWebkit=process.argv.includes('--webkit')
const browser=useWebkit?await webkit.launch():await chromium.launch({executablePath:bin})
try{
const page=await browser.newPage({viewport:{width:1410,height:930}})
const problems=[]
page.on("pageerror",e=>problems.push(e.message))
page.on("console",m=> { if(m.type()==="error") problems.push(m.text())})
page.on("request",req=>{if(!req.url().startsWith("file:")) problems.push("unexpected network")})
await page.goto(pathToFileURL(path.resolve(process.argv.slice(2).find(v=>!v.startsWith('--'))||"design/playtest.html")).href)

const box=page.locator('#slots')
const stat=()=>page.locator('#status').textContent()
assert((await stat()).includes('In progress'),problems.join(" "))
if(!useWebkit){
 for(const format of ['Letter','A4']){
  const out=await page.pdf({format,preferCSSPageSize:true})
  assert.equal(out.toString('latin1').match(/\/Type\s*\/Page\b/g).length,1,"empty worksheet fits on "+format)
 }
}
await page.click('#manual')
await page.fill('input[name=elapsed]','10:08')
await page.click('#add .primary')
const file=x=>({name:'party.json',mimeType:'application/json', buffer:Buffer.from(JSON.stringify(x))})
const roles={responded:3,offered:2,decided:1,played:2,offers:2,cut:1,rig:0,extra_field:'discard'}
const fixture=i=>({schema:"bullion-bay.match.v1",code:i.toString(16).padStart(16,'0'),automated:i===0,day:"2026-12-29",seats:8,human_seats:4,wall_s:1900,rounds:4,cut:2,rig:1,duels:3,queued:5,first_duel_round:2,orders:35,matched:7,pause_s:2,longest_gap_s:45,round_times:[82,130,60,151],version:"0.2.0",online:true,seat_interruptions:0,lineup_changes:0,participation:i===1?roles:undefined})
await page.setInputFiles('#import',[0,1,1,2,3,4].map(i=>file(fixture(i))))
await page.waitForFunction(()=>document.querySelectorAll('.entry').length===5)
console.log(await page.textContent('#notice'))
for(let i=0;i<5;i++){
 let item=box.locator('details.entry').nth(i)
 await item.evaluate(e=>e.open=true)
 await item.locator('select[data-k=again]').selectOption(i<3?'yes':'no')
 await item.locator('select[data-k=moment]').selectOption('yes')
 await item.locator('textarea[data-k=story]').fill('QA only <img onerror="throw 1">')
 await item.locator('[data-done]').click()
}
assert((await stat()).includes('Time check pending'),await stat())
assert((await page.locator('#overview').textContent()).includes("Players answered 1 of 2"))
const rematch=box.locator('.entry').nth(1)
await rematch.evaluate(e=>e.open=true)
await rematch.locator('[data-repeat]').check()
assert((await stat()).includes('In progress'))
await page.reload()
await rematch.evaluate(e=>e.open=true)
assert(await rematch.locator('[data-repeat]').isChecked())
await rematch.locator('[data-repeat]').uncheck()
assert((await stat()).includes('Time check pending'))
const full=i=>({...fixture(i),human_seats:8,human_min:8,human_finish:8,rounds:12,round_times:Array(12).fill(225),wall_s:2700})
await page.setInputFiles('#import',[{...fixture(8),human_seats:1},{...fixture(9),human_seats:8},
 {...full(10),human_min:7,seat_interruptions:1},{...full(11),human_min:6,human_finish:6},
 {...full(12),human_min:undefined},{...full(13),lineup_changes:1},{...full(14),rounds:3},
 {...full(15),human_min:9},{...full(16),extra_time:true}].map(file))
await page.waitForFunction(()=>document.querySelectorAll('.entry').length===12)
assert((await stat()).includes('Time check pending'),await stat())
await page.setInputFiles('#import',[file({...full(6),auctions:2,sold:1,specials:[2,2,2],seat_interruptions:0})])
await page.waitForFunction(()=>document.querySelectorAll('.entry').length===13)
assert((await stat()).includes('Target met'),await stat())
const [download]=await Promise.all([page.waitForEvent("download"),page.click("#save")])
const data=JSON.parse(fs.readFileSync(await download.path()))
assert.equal(data.data.length,13)
assert.equal(data.data[1].report.participation.extra_field,undefined)
assert.equal(data.data[1].report.participation.offered,2)
assert.equal(data.data.at(-2).report.extra_time,true)
assert.equal(data.data.at(-1).report.sold,1)
assert.equal(data.data.at(-1).report.human_min,8)
await page.reload()
assert((await stat()).includes('Target met'))
assert.equal(await page.locator("img").count(),0)
await page.evaluate(()=>window.dispatchEvent(new Event('beforeprint')))
assert.equal(await page.locator('#paper article').count(),13)
assert.equal(await page.locator("#paper img").count(),0)
assert((await page.locator('#paper').textContent()).includes('QA only <img'))
await page.evaluate(()=>window.dispatchEvent(new Event('afterprint')))
if(process.env.CAPTURES){
 const dest=process.env.CAPTURES
 fs.mkdirSync(dest,{recursive:true})
 await box.locator('.entry').nth(1).evaluate(e=>e.open=true)
 for(const width of [1360,390]){
  await page.setViewportSize({width,height:1050})
  await page.screenshot({path:path.join(dest,'scorecard-'+width+'.png')})
 }
}
await page.setInputFiles('#import',[file({...full(7),wall_s:2701})])
await page.waitForFunction(()=>document.querySelectorAll('.entry').length===14)
assert((await stat()).includes('Needs a revision'))
for(const width of [1280,880,391,320]){
 await page.setViewportSize({width,height:844})
 let spread=await page.evaluate(()=>document.body.scrollWidth-window.innerWidth)
 assert(spread<2,"horizontal overflow "+width+' '+spread)
}
// an empty seat's auto-roll, a modified export, or an old manual time cannot supply the benchmark
await page.setViewportSize({width:1180,height:810})
await page.evaluate(()=>localStorage.clear())
await page.reload()
await page.setInputFiles('#import',[
 {...full(101),participation:{...roles,responded:7}},
 {...full(102),manual:true},
 {...full(103),participation:{...roles,offered:4}},
 {...full(104),participation:{...roles,cut:2,rig:1}},
 {...full(105),online:false},
 {...full(106),day:'2026-02-29'},
 {...full(107),seat_interruptions:undefined},
 {...full(108),extra_time:0},
 {...full(109),participation:{...roles,responded:1}},
 {...full(110),rounds:14,round_times:Array(14).fill(183)}
].map(file))
await page.waitForFunction(()=>document.querySelectorAll('.entry').length===6)
assert((await page.locator('#metrics .metric').last().textContent()).includes('—'))
assert((await page.locator('#notice').textContent()).includes('4 invalid'))
await page.click('#manual')
assert(await page.locator('input[name=standard]').isVisible())
assert(await page.locator('select[name=online]').isDisabled())
await page.fill('input[name=elapsed]','44:59')
await page.click('#add .primary')
assert(await page.locator('#add').isVisible())
await page.check('input[name=standard]')
await page.click('#add .primary')
assert((await page.locator('#metrics .metric').last().textContent()).includes('44:59'))
await page.setInputFiles('#import',[file(fixture(1)),file(data)])
await page.waitForFunction(()=>document.querySelector('#notice').textContent.includes("1 observation restored"))
await page.reload()
assert((await page.locator('textarea[data-k=story]').count())<=5)
const [download2]=await Promise.all([page.waitForEvent('download'),page.click('#save')])
const restored=JSON.parse(fs.readFileSync(await download2.path()))
assert.equal(restored.data.find(t=>t.report.code===fixture(1).code).again,'yes')
assert.equal(restored.data.find(t=>t.report.wall_s===2699).report.standard,true)
console.log('browser problems',problems)
assert(!problems.length)
console.log("PASS scorecard")
} finally {await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
