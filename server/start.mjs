#!/usr/bin/env node
// Private playtest launcher. One origin serves the Web export and upgrades
// /room to a local, headless Godot authority. No proxying to remote hosts.
import {spawn} from 'node:child_process'
import {createHash} from 'node:crypto'
import {existsSync, readFileSync} from 'node:fs'
import {createServer} from 'node:http'
import {connect, createServer as createTCP, isIPv4} from 'node:net'
import {networkInterfaces} from 'node:os'
import {dirname, join, extname, resolve} from 'node:path'
import {fileURLToPath} from 'node:url'
import {gzipSync} from 'node:zlib'
import {createInterface} from 'node:readline'

const root = resolve(dirname(fileURLToPath(import.meta.url)), '..')
const args = process.argv.slice(2)
function option(flag, fallback) {
  const i = args.indexOf(flag)
  if(i < 0) return fallback
  if(!args[i+1] || args[i+1].startsWith('--')) throw Error('Missing value after '+flag)
  return args[i+1]
}
const loopback = '127.0.0.1'
const available=Object.values(networkInterfaces()).flat().filter(i=>i?.family==='IPv4'&&!i.internal).map(i=>i.address)
const privateIP = a => isIPv4(a) && /^(192\.168\.|10\.|172\.(1[6-9]|2\d|3[01])\.)/.test(a)
const lan=[...new Set(available.filter(privateIP))]
if(args.includes('--list')) {
  console.log(lan.length?lan.join('\n'):'No private IPv4 address found')
  process.exit(0)
}
async function chooseNetwork() {
  if(args.includes('--bind') || args.includes('--origin')) throw Error('Choose the network here or provide a bind address, not both.')
  const choices=[loopback,...lan]
  console.log('\n   CAPITALIST PARTY    /    PRIVATE BROWSER PLAYTEST\n')
  console.log('   1. Just this computer')
  for(let i=1;i<choices.length;i++)console.log('   '+(i+1)+'. Trusted network at '+choices[i])
  console.log(lan.length?'\nNetwork play lets anyone on that network open the page and create rooms.':
    '\nNo private IPv4 address found. Connect to your network and try again for group play.')
  process.stdout.write('Choose a number, or press Enter for this computer only. ')
  const input=createInterface({input:process.stdin,output:process.stdout,crlfDelay:Infinity})
  let answer
  for await(const line of input){answer=line.trim()||'1';break}
  if(!answer||!/^\d+$/.test(answer)||!choices[Number(answer)-1]) {
    console.error('No server started.')
    process.exit(1)
  }
  return choices[Number(answer)-1]
}
const bind=args.includes('--choose')?await chooseNetwork():option('--bind',loopback)
if(bind!==loopback&&!lan.includes(bind)) throw Error('Use the default loopback or one private local address from --list.')
const port=Number(option('--port',8787))
if(!Number.isInteger(port)||port<1024||port>65535) throw Error('Use a port between 1024 and 65535.')
const local='http://'+bind+':'+port
const origin=option('--origin',local)
if(origin!==local && (!origin.startsWith('https://') || new URL(origin).origin!==origin || bind!==loopback))
  throw Error('The reverse-proxy origin must be a bare HTTPS origin with a loopback backend.')
const authority=new URL(origin).host
const bundled=existsSync(join(root,'server','Web','index.html'))
const dir=option('--web',bundled?join(root,'server','Web'):join(root,'build','Web'))
const names=['index.html','index.js','index.wasm','index.pck','index.icon.png','index.apple-touch-icon.png','index.png',
  'index.audio.position.worklet.js','index.audio.worklet.js']
const types={'.wasm':'application/wasm','.js':'text/javascript; charset=UTF-8','.html':'text/html; charset=UTF-8','.png':'image/png','.pck':'application/octet-stream'}
const pages=new Map()
for(const name of names) {
  const path=join(dir,name)
  if(!existsSync(path)) {
    if(['index.png','index.apple-touch-icon.png'].includes(name)) continue
    throw Error('Missing Web build. Export the Browser preset first. Expected '+path)
  }
  const raw=readFileSync(path)
  const zipped=/\.(wasm|js|html|pck)$/.test(name)?gzipSync(raw,{level:4}):null
  // One weak validator for equivalent representations. A new build changes
  // only its affected files, including between launches on the same port.
  const tag='"'+createHash('sha256').update(raw).digest('base64url')+'"'
  pages.set('/'+name,{raw,zipped,tag,type:types[extname(name)]})
}
const windows=process.platform==='win32'
const desktop=process.platform==='darwin'?'Mac/Capitalist Party.app/Contents/MacOS/Capitalist Party':
  windows?'Windows/Capitalist Party.exe':'Linux/Capitalist Party.x86_64'
const native=bundled?join(root,desktop.slice(desktop.indexOf('/')+1)):join(root,'build',desktop)
const executable=option('--game',args.includes('--source')?'':native)
let game=executable, prefix=[]
if (!game||!existsSync(game)) {
  if(!existsSync(join(root,'game','project.godot'))) throw Error('Keep the matching desktop build beside the server or use --game.')
  game=process.env.GODOT_BIN || (windows?'godot':join(root,'tools','godot.sh'))
  prefix=['--path',join(root,'game')]
}
const probe=createTCP()
const internalPort=await new Promise((resolve,reject)=>{
  probe.once('error',reject)
  probe.listen(0,loopback,()=>{const p=probe.address().port;probe.close(()=>resolve(p))})
})
const service=spawn(game,[...prefix,'--headless','--audio-driver','Dummy','--','--party-service',String(internalPort)],
  {cwd:root,stdio:['ignore','pipe','pipe'],windowsHide:true})
const sockets=new Set()
const http=createServer({headersTimeout:12000,requestTimeout:15000},(req,res)=>{
  if(req.headers.host!==authority || !['GET','HEAD'].includes(req.method))return res.writeHead(403).end()
  const path=req.url.split('?')[0]
  const page=pages.get(path==='/'?'/index.html':path)
  if(!page)return res.writeHead(404).end()
  // Recheck with the host on every launch, including same-tab recovery.
  // A returning player should not have to fetch the engine again.
  const cache={'Cache-Control':'private, no-cache','Vary':'Accept-Encoding','ETag':'W/'+page.tag}
  const matches=(req.headers['if-none-match']||'').split(',').some(t=>{
    const value=t.trim()
    return value==='*'||value.replace(/^W\//,'')===page.tag
  })
  if(matches)return res.writeHead(304,cache).end()
  const compress=page.zipped && (req.headers['accept-encoding']||'').split(',').some(pref=>{
    const [coding,quality='q=1']=pref.trim().toLowerCase().split(/\s*;\s*/)
    return coding==='gzip' && Number(quality.replace(/^q\s*=/,''))>0
  })
  const content=compress?page.zipped:page.raw
  const headers={
    ...cache,'Content-Type':page.type,'Content-Length':content.length,
    'X-Content-Type-Options':'nosniff','Referrer-Policy':'no-referrer',
    'X-Frame-Options':'DENY','Permissions-Policy':'camera=(), microphone=(), geolocation=()'
  }
  if(compress) headers['Content-Encoding']='gzip'
  res.writeHead(200,headers)
  res.end(req.method==='HEAD'?null:content)
})
http.maxConnections=150
http.on('connection', socket=>{sockets.add(socket);socket.once('close',()=>sockets.delete(socket))})
http.on('upgrade',(req,socket,head)=>{
  const h=req.headers
  // The service accepts private invitations only, and the web client connects
  // back to its own origin. Native guests have no browser Origin header.
  if(req.method!=='GET'||req.url!=='/room'||h.host!==authority||
    (h.origin!==undefined&&h.origin!==origin)||h.upgrade?.toLowerCase()!=='websocket'||
    !/^[a-zA-Z0-9+/]{22}==$/.test(h['sec-websocket-key']||'')||h['sec-websocket-version']!=='13') {
    socket.end('HTTP/1.1 403 Forbidden\r\nConnection: close\r\n\r\n')
    return
  }
  socket.setNoDelay(true)
  const backend=connect(internalPort,loopback,()=>{
    backend.setNoDelay(true)
    backend.write(['GET /room HTTP/1.1','Host: '+loopback+':'+internalPort,'Connection: Upgrade','Upgrade: websocket',
      'Sec-WebSocket-Version: 13','Sec-WebSocket-Key: '+h['sec-websocket-key'],'',''].join('\r\n'))
    if(head.length)backend.write(head)
    socket.pipe(backend).pipe(socket)
  })
  backend.on('error',()=>socket.destroy())
  socket.on('error',()=>backend.destroy())
  backend.on('close',()=>socket.destroy())
  socket.on('close',()=>backend.destroy())
})
let stopped=false,started=false
function finish(code) {
  if(stopped)return
  stopped=true
  for(const socket of sockets)socket.destroy()
  http.close()
  if(service.exitCode===null)service.kill()
  process.exitCode=code
}
http.on('error',err=>{console.error(err.message);finish(1)})
service.once('exit',()=>{if(!stopped){console.error('The local room service exited.');finish(1)}})
service.once('error',err=>{console.error(err.message);finish(1)})
service.stderr.pipe(process.stderr)
// Export templates may fully buffer stdout when they have no terminal.
// Confirm that the service is accepting connections before opening the page.
service.stdout.resume()
function checkReady() {
  if(stopped||started)return
  const test=connect(internalPort,loopback)
  test.setTimeout(1000,()=>test.destroy(new Error('Readiness timeout')))
  test.once('error',()=>{if(!stopped&&!started)setTimeout(checkReady,150)})
  test.once('connect',()=>{test.end();startWeb()})
}
function startWeb() {
  if(stopped||started)return
  started=true
  http.listen(port,bind,()=>{
    console.log('Play Capitalist Party at '+origin+'/')
    console.log(bind===loopback && local===origin?'This playtest is only accessible from this computer.':'Only share the address with trusted playtesters.')
    console.log('Leave this terminal open. Press Control+C to end all rooms.')
    if(args.includes('--launch')) {
      const [cmd,params]=process.platform==='darwin'?['open',[origin+'/']]:
        windows?['rundll32',['url.dll,FileProtocolHandler',origin+'/']]:['xdg-open',[origin+'/']]
      spawn(cmd,params,{stdio:'ignore',detached:true}).on('error',()=>console.log('Open the link above to play.')).unref()
    }
  })
}
checkReady()
setTimeout(()=>{if(!started&&!stopped){console.error('The room service did not start in time.');finish(1)}},30000).unref()
for(const sig of ['SIGINT','SIGTERM','SIGHUP'])process.once(sig,()=>finish(0))
process.once('exit',()=>{if(service.exitCode===null&&!service.killed)service.kill()})
