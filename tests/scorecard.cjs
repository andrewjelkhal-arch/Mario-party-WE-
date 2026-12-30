const { chromium }=require("playwright")
const assert=require("node:assert/strict")
const {pathToFileURL}=require("url")
const path=require("path")
const fs=require("fs")
// Optional. Run with Playwright installed in a separate dev checkout.
;(async()=>{
const bin=process.env.CHROMIUM_BIN
const browser=await chromium.launch({executablePath:bin})
try{
const page=await browser.newPage({viewport:{width:1410,height:930}})
const problems=[]
page.on("pageerror",e=>problems.push(e.message))
page.on("console",m=> { if(m.type()==="error") problems.push(m.text())})
page.on("request",req=>{if(!req.url().startsWith("file:")) problems.push("unexpected network")})
await page.goto(pathToFileURL(path.resolve(process.argv[2]||"design/playtest.html")).href)

const box=page.locator('#slots')
const stat=()=>page.locator('#status').textContent()
assert((await stat()).includes('In progress'),problems.join(" "))
await page.click('#manual')
await page.fill('input[name=elapsed]','10:08')
await page.click('#add .primary')
const file=x=>({name:'party.json',mimeType:'application/json', buffer:Buffer.from(JSON.stringify(x))})
const fixture=i=>({schema:"bullion-bay.match.v1",code:i.toString(16).padStart(16,'0'),automated:i===0,day:"2026-12-29",seats:8,human_seats:4,wall_s:1900,rounds:4,cut:2,rig:1,duels:3,queued:5,first_duel_round:2,orders:35,matched:7,pause_s:2,longest_gap_s:45,round_times:[82,130,60,151],version:"0.2.0"})
await page.setInputFiles('#import',[0,1,1,2,3,4].map(i=>file(fixture(i))))
await page.waitForFunction(()=>document.querySelectorAll('.entry').length===5)
console.log(await page.textContent('#notice'))
for(let i=0;i<5;i++){
 let item=box.locator('details').nth(i)
 await item.evaluate(e=>e.open=true)
 await item.locator('select[data-k=again]').selectOption(i<3?'yes':'no')
 await item.locator('select[data-k=moment]').selectOption('yes')
 await item.locator('textarea[data-k=story]').fill('QA only <img onerror="throw 1">')
 await item.locator('[data-done]').click()
}
assert((await stat()).includes('Time check pending'),await stat())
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
assert.equal(data.data.at(-2).report.extra_time,true)
assert.equal(data.data.at(-1).report.sold,1)
assert.equal(data.data.at(-1).report.human_min,8)
await page.reload()
assert((await stat()).includes('Target met'))
assert.equal(await page.locator("img").count(),0)
await page.setInputFiles('#import',[file({...full(7),wall_s:2701})])
await page.waitForFunction(()=>document.querySelectorAll('.entry').length===14)
assert((await stat()).includes('Needs a revision'))
for(const width of [1280,880,391,320]){
 await page.setViewportSize({width,height:844})
 let spread=await page.evaluate(()=>document.body.scrollWidth-window.innerWidth)
 assert(spread<2,"horizontal overflow "+width+' '+spread)
}
console.log('browser problems',problems)
assert(!problems.length)
console.log("PASS scorecard")
} finally {await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1})
