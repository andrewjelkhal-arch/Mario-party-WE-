// Optional check for the packaged browser launcher, with no browser auto-open.
// Only select the default loopback. Test failed inputs before starting Godot.
import assert from 'node:assert/strict'
import {spawn, spawnSync} from 'node:child_process'
import {once} from 'node:events'
import {createServer} from 'node:net'
import {resolve} from 'node:path'
import {setTimeout as wait} from 'node:timers/promises'

const path=resolve(process.argv[2] || 'server/start.mjs')
for (const input of ['0\n','-1\n','1 and 2\n','']) {
  const result=spawnSync(process.execPath,[path,'--choose'],{input,encoding:'utf8',timeout:5000})
  assert.equal(result.status,1)
  assert.match(result.stderr,/No server started/)
}
const probe=createServer()
probe.listen(0,'127.0.0.1')
await once(probe,'listening')
const port=probe.address().port
probe.close()
await once(probe,'close')
const args=[path,'--choose','--port',String(port)]
if(process.argv.includes('--source'))args.push('--source')
const service=spawn(process.execPath,args,{stdio:'pipe'})
const exit=once(service,'exit')
let output='',errors=''
service.stdout.on('data',b=>{output+=b})
service.stderr.on('data',b=>{errors+=b})
try {
  service.stdin.end('\n')
  const origin='http://127.0.0.1:'+port
  const end=Date.now()+33000
  while(!output.includes('Play Capitalist Party at '+origin+'/') && Date.now()<end && service.exitCode===null)await wait(100)
  assert.ok(output.includes('only accessible from this computer'),errors || 'No loopback launch')
  let fresh=0, saved=0
  const tags=new Set()
  for (const [part,type] of [['/','text/html'],['/index.wasm','application/wasm'],['/index.pck','application/octet-stream']]) {
    const res=await fetch(origin+part,{method:'HEAD',signal:AbortSignal.timeout(6000)})
    assert.equal(res.status,200)
    assert.ok(res.headers.get('Content-Type').startsWith(type))
    assert.ok(Number(res.headers.get('Content-Length'))>1024)
    const tag=res.headers.get('etag')
    assert.match(tag,/^W\/"[\w-]+"$/)
    tags.add(tag)
    assert.match(res.headers.get('Cache-Control'),/private, no-cache/)
    assert.equal(res.headers.get('Vary'),'Accept-Encoding')
    const first=await fetch(origin+part,{method:'HEAD',headers:{'Accept-Encoding':'gzip','If-None-Match':'W/"outdated"' }})
    assert.equal(first.status,200)
    assert.equal(first.headers.get('Content-Encoding'),'gzip')
    const bytes=Number(first.headers.get('Content-Length'))
    fresh+=bytes
    const standard=await fetch(origin+part,{method:'HEAD',headers:{'Accept-Encoding':'gzip;q=0, identity'}})
    assert.equal(standard.headers.get('Content-Encoding'),null)
    assert.equal(standard.headers.get('etag'),tag)
    assert.ok(Number(standard.headers.get('Content-Length'))>bytes)
    for (const test of [tag,'W/"old", '+tag.slice(2),'*']){
      const again=await fetch(origin+part,{headers:{'If-None-Match':test}})
      assert.equal(again.status,304)
      assert.equal(again.headers.get('etag'),tag)
      assert.equal((await again.arrayBuffer()).byteLength,0)
    }
    saved+=bytes
  }
  assert.equal(tags.size,3)
  console.log('PASS launcher / cancel, invalid answers, Enter for loopback, Web files, '+fresh+' gzip bytes on first load, '+saved+' avoided on recheck')
} finally {
  if(service.exitCode===null)service.kill('SIGTERM')
  await exit
}
