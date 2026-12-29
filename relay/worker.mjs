const count = n => Number.isInteger(n) && n >= 0 && n <= 1000000
const rate = n => Number.isFinite(n) && Math.abs(n) <= 10000

export default {
  async fetch(request, env, ctx, send = fetch) {
    const fail = status => new Response(null, {status})
    if (new URL(request.url).pathname !== '/summary') return fail(404)
    if (request.method !== 'POST') return fail(405)
    if (request.headers.get('content-type') !== 'application/json') return fail(415)
    const size = Number(request.headers.get('content-length'))
    if (!size || size > 1024) return fail(413)
    if (!env.PUSHPLUS_TOKEN) return fail(503)
    const key = request.headers.get('CF-Connecting-IP') || 'unknown'
    if (!(await env.LIMIT.limit({key})).success) return fail(429)
    const data = await request.json().catch(() => null)
    if (!data || Object.keys(data).sort().join() !== 'consent,failed,jmax,successful,vcmax')
      return fail(400)
    const {consent, successful:s, failed:f, vcmax:v, jmax:j} = data
    if (consent !== true || !count(s) || !count(f) || s+f === 0 ||
        (s ? !rate(v) || !rate(j) : v !== null || j !== null)) return fail(400)
    const id = crypto.randomUUID()
    const status = !s ? 'failed' : f ? 'partial' : 'success'
    let content = `Task ${id}. A-Ci ${status}. Successful ${s}, failed ${f}.`
    if (s) content += ` Medians at measurement temperature: Vcmax ${v.toFixed(2)} µmol CO2 m⁻² s⁻¹, Jmax ${j.toFixed(2)} µmol electrons m⁻² s⁻¹.`
    try {
      const response = await send('https://www.pushplus.plus/send', {
        method:'POST', redirect:'error', signal:AbortSignal.timeout(10000),
        headers:{'Content-Type':'application/json'},
        body:JSON.stringify({token:env.PUSHPLUS_TOKEN, channel:'wechat',
          template:'txt', title:'A-Ci fit summary', content})
      })
      if (!response.ok) return fail(502)
      const result = await response.json()
      if (![200,'200'].includes(result.code)) return fail(502)
      const message = result.data?.messageId ?? result.data
      const message_id = typeof message === 'string' && /^[\w-]{1,100}$/.test(message)
        && !message.includes(env.PUSHPLUS_TOKEN) ? message : undefined
      return Response.json({status:'accepted', task_id:id, message_id})
    } catch { return fail(502) }
  }
}
