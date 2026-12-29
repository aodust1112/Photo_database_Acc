import assert from 'node:assert/strict'
import worker from './worker.mjs'
const env = {PUSHPLUS_TOKEN:'dummy-secret', LIMIT:{limit:()=>({success:true})}}
const data = {successful:1,failed:0,consent:true,vcmax:80,jmax:120}
let calls = 0
async function run(change={}, code=200) {
  const body = JSON.stringify({...data,...change})
  const req = new Request('https://example.org/summary',{method:'POST',body,
    headers:{'content-type':'application/json','content-length':String(body.length)}})
  return worker.fetch(req,env,null,async (url,opts)=>{
    calls++
    assert.equal(url,'https://www.pushplus.plus/send')
    assert.equal(JSON.parse(opts.body).token,env.PUSHPLUS_TOKEN)
    return Response.json({code,data:'abc'})
  })
}
const result = await (await run()).json()
assert.equal(result.message_id,'abc')
assert(!JSON.stringify(result).includes(env.PUSHPLUS_TOKEN))
assert.equal((await run({successful:0,failed:1,vcmax:null,jmax:null})).status,200)
assert.equal((await run({},500)).status,502)
for (const bad of [{consent:false},{path:'x'},{failed:-1},{jmax:'x'}])
  assert.equal((await run(bad)).status,400)
env.LIMIT.limit=()=>({success:false})
assert.equal((await run()).status,429)
assert.equal(calls,3)
