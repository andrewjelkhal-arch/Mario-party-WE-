// Exercise the game shell's small streaming WebM adapter without a GPU.
// Synthetic block payloads validate container boundaries, never codecs.
import assert from 'node:assert/strict'
import {readFileSync} from 'node:fs'
import {runInNewContext} from 'node:vm'

const shell=readFileSync(new URL('../game/web/start.html',import.meta.url),'utf8')
const start=shell.indexOf('async function indexClip(')
assert(start>0)
const index=runInNewContext('('+shell.slice(start,shell.indexOf('function releaseClip(',start))+')',{Blob})
const b=(...items)=>Buffer.from(items.flat(Infinity))
const el=(id,...children)=>{
  const body=Buffer.concat(children)
  return Buffer.concat([Buffer.from(id,'hex'),b(128+body.length),body])
}
const unknown=id=>Buffer.concat([Buffer.from(id,'hex'),b(1,255,255,255,255,255,255,255)])
const block=(track,ms,key)=>el('a3',b(128+track,ms>>8,ms&255,key?128:0,1,2,3))
const track=(id,type)=>el('ae',el('d7',b(id)),el('83',b(type)))
const file=buffer=>new Blob([buffer],{type:'video/webm'})
const marker=Buffer.from('1f43b675','hex')
const first=el('1a45dfa3',el('4282',Buffer.from('webm')))
const seg=unknown('18538067')
const scale=el('2ad7b1',b(15,66,64))
const info=el('1549a966',scale)
for(const vid of [1,2]){
  const audio=3-vid
  const tracks=el('1654ae6b',track(vid,1),track(audio,2))
  const chunks=Buffer.concat([unknown('1f43b675'),el('e7',b(0)),block(vid,0,true),block(audio,0,true),
    block(vid,27,false),unknown('1f43b675'),el('e7',b(3,232)),block(vid,1,true),
    block(audio,2,true),block(audio,22,true)])
  const prefix=Buffer.concat([first,seg,info,tracks])
  const source=file(Buffer.concat([prefix,chunks,vid===1?Buffer.alloc(0):el('1c53bb6b',b(9))]))
  const ready=await index(source)
  const result=Buffer.from(await ready.arrayBuffer())
  const origin=first.length+seg.length
  assert.equal(ready.type,'video/webm')
  assert.equal(result.readUInt32BE(origin-4),ready.size-origin)
  assert.equal(result.readDoubleBE(result.indexOf(Buffer.from('448988','hex'))+3),1042)
  const finite=Buffer.from(chunks)
  const second=finite.lastIndexOf(marker)
  for(const [a,z] of [[0,second],[second,finite.length]]){
    finite.fill(0,a+5,a+8)
    finite.writeUInt32BE(z-a-12,a+8)
  }
  assert.deepEqual(result.subarray(-chunks.length),finite)
  const pointers=Buffer.from([0xf1,0x84])
  let pos=-1
  for(const offset of [0,chunks.lastIndexOf(marker)]){
    pos=result.indexOf(pointers,pos+1)
    assert(pos>0)
    assert.equal(result.readUInt32BE(pos+2)+origin,result.length-chunks.length+offset)
  }
  assert.equal(result.indexOf(pointers,pos+1),-1)
  assert.equal(await index(ready),ready)
  for(const other of [new Blob([source],{type:'video/mp4'}),file(prefix),file(new Uint8Array(20)),
    file(Buffer.concat([prefix,unknown('1f43b675'),el('e7',b(3)),block(vid,0,true)])),
    file(Buffer.concat([prefix,chunks,el('bf',b(1,2,3,4))]))]){
    assert.equal(await index(other),other)
  }
}
console.log('PASS recording / duration, two stream orders, seek offsets, preserved payload and fallbacks')
