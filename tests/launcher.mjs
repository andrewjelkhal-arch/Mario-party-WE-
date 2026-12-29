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
  for (const [part,type] of [['/','text/html'],['/index.wasm','application/wasm'],['/index.pck','application/octet-stream']]) {
    const res=await fetch(origin+part,{method:'HEAD',signal:AbortSignal.timeout(6000)})
    assert.equal(res.status,200)
    assert.ok(res.headers.get('Content-Type').startsWith(type))
    assert.ok(Number(res.headers.get('Content-Length'))>1024)
  }
  console.log('PASS launcher / cancel, invalid answers, Enter for loopback, Web files')
} finally {
  if(service.exitCode===null)service.kill('SIGTERM')
  await exit
}
