import test from 'node:test'
import assert from 'node:assert/strict'
import { randomBytes } from 'node:crypto'
import { once } from 'node:events'
import { runInNewContext } from 'node:vm'
import { createApp, openStore, operate } from './server.mjs'

const key = () => randomBytes(32).toString('base64url')
const initial = {
  title: '周六晚饭 · 4 人', version: 1, mode: 'choice',
  items: [
    { name: '松灯小馆 · 河畔店', image: 'river', reason: '窗边好聊天', question: '能预订吗？', sources: [
      { url: 'https://b23.tv/AB3c', label: '视频 · 核对分店' },
    ] },
    { name: '巷口小院 · 南门店', image: '', reason: '院子', question: '', sources: [] },
  ],
}

async function run(t) {
  const db = openStore(':memory:')
  let now = 1798842000000
  const app = createApp(db, () => now).listen(0, '127.0.0.1')
  await once(app, 'listening')
  t.after(async () => {
    app.close()
    await once(app, 'close')
    db.close()
  })
  const base = 'http://127.0.0.1:' + app.address().port
  const owner = key()
  const api = (method = 'POST', auth = owner, data = initial) => fetch(base + '/api/share', {
    method,
    headers: { authorization: 'Bearer ' + auth, 'content-type': 'application/json' },
    body: method === 'POST' ? JSON.stringify(data) : undefined,
  })
  const read = (id, report = false) => fetch(base + '/s/' + id + (report ? '/report' : ''), {
    method: report ? 'POST' : 'GET',
  })
  const admin = (op, id) => operate(db, op, id, now)
  return { api, owner, read, db, admin, now, elapse: ms => { now += ms } }
}

async function checkGone(response) {
  assert.equal(response.status, 410)
  assert.match(response.headers.get('cache-control'), /no-store/)
  const html = await response.text()
  assert.match(html, /这份清单已失效/)
  assert.doesNotMatch(html, /周六晚饭|松灯|南门|核对分店|b23\.tv|river\.jpg|窗边/)
}

test('concurrent confirmation, retry and post-timeout lookup preserve W1, republishing creates W2', async t => {
  const { api, owner, read } = await run(t)
  assert.equal((await api('GET')).status, 404)
  const responses = await Promise.all([api(), api(), api()])
  assert.deepEqual(responses.map(r => r.status).sort(), [200, 200, 201])
  const first = await responses[0].json()
  assert.equal(first.active, true)
  for (const response of responses.slice(1)) assert.deepEqual(await response.json(), first)
  assert.deepEqual(await (await api('GET')).json(), first)
  const edited = { ...initial, title: '周日出发', mode: 'route', version: 2, items: [...initial.items].reverse() }
  assert.deepEqual(await (await api('POST', owner, edited)).json(), first)
  const second = await (await api('POST', key(), edited)).json()
  assert.notEqual(second.id, first.id)
  const original = await (await read(first.id)).text()
  assert.match(original, /周六晚饭.*① 松灯.*看依据.*② 巷口.*W1/s)
  assert.equal(original.match(/看依据/g).length, 1)
  assert(!original.includes(owner))
  assert.match(await (await read(second.id)).text(), /周日出发.*依次出发.*① 巷口.*② 松灯.*W2/s)
})

test('reader, guessed owner and missing confirmation cannot revoke, paused publication still allows revoke', async t => {
  const { api, read, admin, db } = await run(t)
  const first = await (await api()).json()
  assert.equal((await api('DELETE', first.id)).status, 401)
  assert.equal((await api('DELETE', key())).status, 404)
  admin('pause')
  assert.equal((await api('POST', key())).status, 423)
  assert.equal((await read(first.id)).status, 200)
  for (const method of ['DELETE', 'DELETE', 'POST']) {
    assert.deepEqual(await (await api(method)).json(), { ...first, active: false })
  }
  assert.equal(db.prepare('SELECT body FROM shares').get().body, null)
  await checkGone(await read(first.id))
  admin('resume')
  assert.equal((await api('POST', key())).status, 201)
})

test('168 hours to the millisecond, even before scheduled cleanup', async t => {
  const { api, read, db, now, elapse } = await run(t)
  const { id, expiresAt } = await (await api()).json()
  assert.equal(expiresAt - now, 168 * 3600000)
  elapse(168 * 3600000 - 1)
  assert.equal((await read(id)).status, 200)
  elapse(1)
  assert.equal((await (await api('GET')).json()).active, false)
  await checkGone(await read(id))
  assert.equal(db.prepare('SELECT body FROM shares').get().body, null)
})

test('return from a source conceals the cached page and revalidates once after revocation', async t => {
  const { api, read } = await run(t)
  const { id } = await (await api()).json()
  const response = await read(id + '?from=singlemessage&isappinstalled=0')
  assert.equal(response.status, 200)
  const html = await response.text()
  assert.match(html, /① 松灯.*② 巷口/s)
  const icon = html.match(/<link rel="icon" type="image\/png" href="([^"]+)">/)
  assert.ok(icon)
  const image = await fetch(new URL(icon[1], response.url))
  assert.equal(image.status, 200)
  assert.equal(image.headers.get('content-type'), 'image/png')
  await image.arrayBuffer()
  const handlers = {}
  const addEventListener = (event, handler) => { handlers[event] = handler }
  const details = { open: true, querySelector: () => ({ addEventListener }) }
  const document = {
    body: {}, addEventListener, querySelector: () => ({}), querySelectorAll: () => [details],
  }
  let state
  const history = { replaceState: value => { state = structuredClone(value) } }
  const reloads = []
  const location = { reload: () => reloads.push(read(id)) }
  const script = html.match(/<script nonce="[^"]+">([\s\S]+)<\/script>/)[1]
  runInNewContext(script, { document, addEventListener, history, location, scrollY: 175 })
  handlers.pagehide()
  assert.equal(document.body.hidden, true)
  assert.deepEqual(state, { rows: [0], y: 175 })
  await api('DELETE')
  document.hidden = false
  handlers.visibilitychange()
  handlers.pageshow({ persisted: true })
  assert.equal(document.body.hidden, true)
  assert.equal(reloads.length, 1)
  await checkGone(await reloads[0])
})

test('complaints need moderation, removal blocks subsequent requests and clears complaint', async t => {
  const { api, read, admin } = await run(t)
  const { id } = await (await api()).json()
  assert.match(await (await read(id, true)).text(), /已收到投诉/)
  await read(id, true)
  assert.deepEqual(admin('reports').map(r => r.id), [id])
  assert.equal((await read(id)).status, 200)
  admin('remove', id)
  assert.equal(admin('reports').length, 0)
  await checkGone(await read(id))
  await checkGone(await read(id, true))
})

test('allow only approved fields, covers and ordinary public links', async t => {
  const { api } = await run(t)
  for (const url of [
    'https://www.dianping.com/shop/ABC?token=123',
    'https://xhslink.com/a/1#secret', 'https://b23.tv@other.com/AB3c',
    'https://example.org/invite/123', 'http://127.0.0.1/', 'javascript:alert(1)',
  ]) {
    const data = structuredClone(initial)
    data.items[0].sources[0].url = url
    assert.equal((await api('POST', key(), data)).status, 422)
  }
  for (const change of [
    { privateNote: '私密标记' }, { image: 'https://example.com/cover' }, { name: '' },
    { reason: '打开 https://example.org/invite' }, { question: '提取码 1234' },
  ]) {
    const data = structuredClone(initial)
    Object.assign(data.items[0], change)
    assert.equal((await api('POST', key(), data)).status, 422)
  }
})

test('plain text stays escaped, no referrer, no public caching or indexing', async t => {
  const { api, read } = await run(t)
  const data = { ...initial, title: '<img src="invalid">测试标题' }
  const { id } = await (await api('POST', key(), data)).json()
  const response = await read(id)
  assert.equal(response.headers.get('referrer-policy'), 'no-referrer')
  assert.match(response.headers.get('content-security-policy'), /default-src 'none'/)
  assert.match(response.headers.get('x-robots-tag'), /noindex/)
  assert.match(response.headers.get('cache-control'), /no-store/)
  assert.match(await response.text(), /&lt;img src=&quot;invalid&quot;&gt;/)
})

test('publication throttling leaves status, retry and removal available', async t => {
  const { api, elapse } = await run(t)
  assert.equal((await api()).status, 201)
  for (let i = 1; i < 15; i++) assert.equal((await api('POST', key())).status, 201)
  assert.equal((await api('POST', key())).status, 429)
  for (const method of ['POST', 'GET', 'DELETE']) assert.equal((await api(method)).status, 200)
  elapse(60_000)
  assert.equal((await api('POST', key())).status, 201)
})
