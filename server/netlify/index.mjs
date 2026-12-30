// Netlify owns the public HTTPS/WebSocket endpoint. The existing authoritative
// room hub is a supervised child on loopback. No browser chooses its address.
import { createServer } from 'node:http'
import { connect, createServer as createTCP } from 'node:net'
import { spawn } from 'node:child_process'
import { createReadStream, createWriteStream } from 'node:fs'
import { mkdtemp } from 'node:fs/promises'
import { tmpdir } from 'node:os'
import { join } from 'node:path'
import { pipeline } from 'node:stream/promises'
import { createGunzip } from 'node:zlib'
import { setTimeout as delay } from 'node:timers/promises'
import { onShutdown } from '@netlify/server'

export const config={
  path:['/room','/room/status'],
  size:'small',scale:{min:0,max:1},
  includedFiles:['runtime/*.gz']
}

const loopback='127.0.0.1'
const clients=new Set()
let closing=false, child, ready, files
async function unpack(){
  const dir=await mkdtemp(join(tmpdir(),'party-'))
  for(const name of ['party','party.pck']){
    await pipeline(createReadStream(join(import.meta.dirname,'runtime',name+'.gz')),
      createGunzip(),createWriteStream(join(dir,name),{mode:name==='party'?0o700:0o600,flags:'wx'}))
  }
  return dir
}

async function start(){
  const dir=await (files??=unpack())
  const port=await new Promise((resolve,reject)=>{
    const test=createTCP()
    test.once('error',reject)
    test.listen(0,loopback,()=>{
      const port=test.address().port
      test.close(()=>resolve(port))
    })
  })
  if(closing)throw Error('Closing')
  const proc=spawn(join(dir,'party'),['--headless','--audio-driver','Dummy','--max-fps','60',
    '--','--party-service',String(port)],{
    cwd:dir,env:{HOME:dir,LANG:'C.UTF-8',GODOT_SILENCE_ROOT_WARNING:'1'},stdio:['ignore','pipe','pipe']})
  child=proc
  let up=false
  proc.stdout.on('data',block=>{if(block.toString().includes('Private party service ready'))up=true})
  proc.stderr.on('data',block=>{if(!up)console.error('Room startup:',block.toString().slice(0,320))})
  proc.once('error',err=>console.error('Room process:',process.arch,err.code))
  proc.once('close',code=>{
    if(proc!==child)return
    if(!closing)console.error('Room process closed',process.arch,code)
    child=undefined
    ready=undefined
    for(const socket of clients)socket.destroy()
  })
  for(let i=0;i<140&&!closing&&proc===child;i++){
    if(up)return port
    // Godot release builds can buffer stdout. A connected port is sufficient.
    const ok=await new Promise(resolve=>{
      const probe=connect(port,loopback,()=>{probe.end();resolve(true)})
      probe.once('error',()=>resolve(false))
      probe.setTimeout(200,()=>probe.destroy(Error('Timeout')))
    })
    if(ok)return port
    await delay(60)
  }
  if(proc===child)proc.kill()
  throw Error('Could not start the room service')
}
function service(){
  return ready??=start().catch(err=>{ready=undefined;throw err})
}

const server=createServer(async(req,res)=>{
  res.setHeader('Cache-Control','no-store')
  if(req.method!=='GET'||req.url!=='/room/status')return res.writeHead(404).end()
  try{
    await service()
    res.writeHead(200,{'Content-Type':'application/json'}).end('{"ready":true}')
  }catch(err){
    console.error('Room service unavailable',err.message)
    res.writeHead(503).end()
  }
})
server.on('upgrade',async(req,socket,head)=>{
  const h=req.headers
  function reject(status){
    socket.end('HTTP/1.1 '+status+'\r\nConnection: close\r\nContent-Length: 0\r\n\r\n')
  }
  socket.on('error',()=>socket.destroy())
  if(req.method!=='GET'||req.url!=='/room'||!h.origin||
    h.origin!=='https://'+h.host||h.upgrade?.toLowerCase()!=='websocket'||
    !/^[a-zA-Z0-9+/]{22}==$/.test(h['sec-websocket-key']||'')||h['sec-websocket-version']!=='13')
    return reject('403 Forbidden')
  if(closing||clients.size>=100)return reject('503 Service Unavailable')
  clients.add(socket)
  socket.once('close',()=>clients.delete(socket))
  socket.pause()
  try{
    const port=await service()
    if(closing||socket.destroyed)return socket.destroy()
    socket.setNoDelay(true)
    const backend=connect(port,loopback,()=>{
      backend.setNoDelay(true)
      backend.write(['GET /room HTTP/1.1','Host: '+loopback+':'+port,'Connection: Upgrade','Upgrade: websocket',
        'Sec-WebSocket-Version: 13','Sec-WebSocket-Key: '+h['sec-websocket-key'],'',''].join('\r\n'))
      if(head.length)backend.write(head)
      socket.pipe(backend).pipe(socket)
    })
    backend.on('error',()=>socket.destroy())
    socket.on('close',()=>backend.destroy())
    backend.on('close',()=>socket.destroy())
  }catch(err){
    console.error('Room startup failed',err.message)
    reject('503 Service Unavailable')
  }
})

onShutdown(()=>{
  closing=true
  for(const socket of clients)socket.destroy()
  child?.kill()
})
export default server
