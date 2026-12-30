import { createHash, randomBytes } from 'node:crypto'
import { createServer } from 'node:http'
import { DatabaseSync } from 'node:sqlite'
import { readFileSync } from 'node:fs'
import { pathToFileURL } from 'node:url'
import { expired, reader, reported, unavailable } from './pages.mjs'

const week = 168 * 60 * 60 * 1000
const covers = ['', 'river', 'courtyard', 'north', 'noodles', 'tart', 'plate']
const pictures = new Map([...covers.slice(1), 'mascot'].map(name => {
  const png = name === 'plate' || name === 'mascot'
  const path = '/images/' + name + (png ? '.png' : '.jpg')
  return [path, { file: new URL('.' + path, import.meta.url), type: png ? 'image/png' : 'image/jpeg' }]
}))

// Keep in sync with publisher.dart. No fragments, queries,
// personal invitations, userinfo, arbitrary hostnames or pasted share text.
const source = new RegExp('^https://(?:' + [
  '(?:www\\.)?xiaohongshu\\.com/(?:explore|discovery/item)/[0-9a-fA-F]+',
  '(?:www\\.|m\\.)?dianping\\.com/(?:shop|review)/[A-Za-z0-9]+',
  '(?:www\\.|m\\.)?bilibili\\.com/video/(?:BV[A-Za-z0-9]+|av[0-9]+)',
  '(?:www\\.)?douyin\\.com/video/[0-9]+',
  'mp\\.weixin\\.qq\\.com/s/[A-Za-z0-9_-]+',
  '(?:xhslink\\.com/(?:a/|o/)?|b23\\.tv/|v\\.douyin\\.com/|m\\.tb\\.cn/h\\.|dpurl\\.cn/)[a-zA-Z0-9_-]+',
].join('|') + ')/?$')

function fields(obj, names) {
  return obj && typeof obj === 'object' && !Array.isArray(obj)
    && Object.keys(obj).every(key => names.includes(key))
}

function text(value, max, optional = false) {
  return typeof value === 'string' && value.length <= max &&
    (optional || value.trim() !== '') &&
    !/https?:\/\/|口令|提取码|邀请码|密码|token=|[\x00-\x1f]/i.test(value)
}

function valid(body) {
  return fields(body, ['title', 'items', 'version', 'mode'])
    && text(body.title, 120)
    && ['choice', 'route'].includes(body.mode)
    && Number.isSafeInteger(body.version) && body.version > 0
    && Array.isArray(body.items) && body.items.length >= 1 && body.items.length <= 200
    && body.items.every(item => fields(item, ['name', 'reason', 'question', 'image', 'sources'])
      && text(item.name, 120) && text(item.reason, 300, true) && text(item.question, 300, true)
      && covers.includes(item.image) && Array.isArray(item.sources)
      && item.sources.every(s => fields(s, ['url', 'label'])
        && text(s.label, 120) && typeof s.url === 'string' && s.url.length <= 2048 && source.test(s.url))
      && new Set(item.sources.map(s => s.url)).size === item.sources.length)
}

export function openStore(filename) {
  const db = new DatabaseSync(filename)
  db.exec(`
    PRAGMA secure_delete = ON;
    PRAGMA busy_timeout = 3000;
    CREATE TABLE IF NOT EXISTS shares (
      owner TEXT PRIMARY KEY, id TEXT UNIQUE NOT NULL,
      expiresAt INTEGER NOT NULL, body TEXT, reportedAt INTEGER
    );
    CREATE INDEX IF NOT EXISTS active_expiry ON shares(expiresAt) WHERE body IS NOT NULL;
    CREATE TABLE IF NOT EXISTS pause (id INTEGER PRIMARY KEY CHECK (id = 1));
  `)
  return db
}

// Leave only a receipt after removal. An old key can never republish a letter.
function sweep(db, now) {
  db.prepare('UPDATE shares SET body=NULL, reportedAt=NULL WHERE body IS NOT NULL AND expiresAt<=?').run(now)
}

// Local operations only. Filesystem permissions guard the moderation queue.
export function operate(db, command, id, now = Date.now()) {
  sweep(db, now)
  switch (command) {
    case 'reports':
      return db.prepare('SELECT id, reportedAt FROM shares WHERE reportedAt IS NOT NULL ORDER BY reportedAt').all()
    case 'remove':
      return db.prepare('UPDATE shares SET body=NULL, reportedAt=NULL WHERE id=?').run(id)
    case 'dismiss':
      return db.prepare('UPDATE shares SET reportedAt=NULL WHERE id=?').run(id)
    case 'pause':
      return db.prepare('INSERT OR IGNORE INTO pause VALUES(1)').run()
    case 'resume':
      return db.prepare('DELETE FROM pause').run()
    default:
      throw Error('Expected serve, reports, remove ID, dismiss ID, pause or resume')
  }
}

export function createApp(db, now = Date.now) {
  const receipt = db.prepare('SELECT id, expiresAt, body IS NOT NULL AS active FROM shares WHERE owner=?')
  const find = db.prepare('SELECT body, expiresAt FROM shares WHERE id=? AND body IS NOT NULL AND expiresAt>?')
  const cleanup = () => sweep(db, now())
  cleanup()
  const timer = setInterval(cleanup, 60_000).unref()
  const requests = new Map()
  function limited(address) {
    const time = now()
    let bucket = requests.get(address)
    if (!bucket || bucket.reset <= time) {
      for (const [key, value] of requests) if (value.reset <= time) requests.delete(key)
      if (requests.size >= 5000) return true
      bucket = { count: 0, reset: time + 60_000 }
      requests.set(address, bucket)
    }
    return ++bucket.count > 15
  }

  async function route(req, res) {
    const nonce = randomBytes(16).toString('base64')
    const headers = {
      'Cache-Control': 'private, no-store',
      'X-Robots-Tag': 'noindex, nofollow, noarchive, nosnippet',
      'Referrer-Policy': 'no-referrer',
      'X-Content-Type-Options': 'nosniff',
      'Content-Security-Policy': `default-src 'none'; img-src 'self'; style-src 'nonce-${nonce}'; script-src 'nonce-${nonce}'; base-uri 'none'; frame-ancestors 'none'; form-action 'self'`,
    }
    function send(code, body, type = 'text/html; charset=utf-8') {
      res.writeHead(code, { ...headers, 'Content-Type': type })
      res.end(body)
    }
    function json(code, data = {}) {
      send(code, JSON.stringify(data), 'application/json')
    }

    const path = req.url.split('?')[0]
    const method = req.method
    if (pictures.has(path) && method === 'GET') {
      const picture = pictures.get(path)
      picture.bytes ??= readFileSync(picture.file)
      return send(200, picture.bytes, picture.type)
    }
    if (path === '/api/share') {
      const token = req.headers.authorization?.match(/^Bearer ([a-zA-Z0-9_-]{43})$/)
      if (!token) return json(401)
      const owner = createHash('sha256').update(token[1]).digest('hex')
      const result = (code = 200) => {
        const row = receipt.get(owner)
        if (!row) return json(404)
        json(code, { ...row, active: !!row.active && row.expiresAt > now() })
      }
      if (method === 'GET') return result()
      if (method === 'DELETE') {
        db.prepare('UPDATE shares SET body=NULL, reportedAt=NULL WHERE owner=?').run(owner)
        return result()
      }
      if (method !== 'POST') return json(405)
      if (receipt.get(owner)) return result()
      if (limited(req.socket.remoteAddress)) return json(429)
      if (!/^application\/json(?:;|$)/i.test(req.headers['content-type'])) return json(400)
      const chunks = []
      let length = 0
      for await (const chunk of req) {
        length += chunk.length
        if (length > 512 * 1024) return json(413)
        chunks.push(chunk)
      }
      let data
      try {
        data = JSON.parse(Buffer.concat(chunks).toString('utf8'))
      } catch {
        return json(400)
      }
      if (!valid(data)) return json(422)
      // Atomic even when a timeout retry or a moderation command races this POST.
      const row = db.prepare(`
        INSERT INTO shares(owner,id,expiresAt,body)
        SELECT ?,?,?,? WHERE NOT EXISTS (SELECT 1 FROM pause)
        ON CONFLICT(owner) DO NOTHING
      `).run(owner, randomBytes(18).toString('base64url'), now() + week, JSON.stringify(data))
      if (!row.changes && !receipt.get(owner)) return json(423)
      return result(row.changes ? 201 : 200)
    }

    const readerPath = path.match(/^\/s\/([A-Za-z0-9_-]{24})(\/report)?$/)
    if (!readerPath) return send(404, expired(nonce))
    const [, id, report] = readerPath
    if (report && method === 'POST') {
      if (req.headers['sec-fetch-site'] === 'cross-site') return json(403)
      const row = db.prepare(`
        UPDATE shares SET reportedAt=COALESCE(reportedAt,?)
        WHERE id=? AND body IS NOT NULL AND expiresAt>?
      `).run(now(), id, now())
      return row.changes ? send(200, reported(nonce, id)) : send(410, expired(nonce))
    }
    if (report || !['GET', 'HEAD'].includes(method)) return json(405)
    const row = find.get(id, now())
    if (!row) {
      cleanup()
      return send(410, expired(nonce))
    }
    return send(200, reader(nonce, id, JSON.parse(row.body), row.expiresAt))
  }

  const server = createServer({ requestTimeout: 15_000 }, (req, res) => {
    route(req, res).catch(() => {
      if (res.headersSent) return res.destroy()
      res.writeHead(503, { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'no-store' })
      res.end(unavailable(req.url))
    })
  })
  server.on('close', () => clearInterval(timer))
  return server
}

if (process.argv[1] && pathToFileURL(process.argv[1]).href === import.meta.url) {
  process.umask(0o077)
  const db = openStore(process.env.SHARE_DB || 'weekend.sqlite')
  const [command = 'serve', id] = process.argv.slice(2)
  if (command === 'serve') {
    const port = Number(process.env.PORT || 8787)
    createApp(db).listen(port, '127.0.0.1', () => console.log('Listening at http://127.0.0.1:' + port))
  } else {
    console.log(operate(db, command, id))
    db.close()
  }
}
