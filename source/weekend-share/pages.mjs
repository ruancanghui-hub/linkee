import { readFileSync } from 'node:fs'

const style = readFileSync(new URL('./reader.css', import.meta.url), 'utf8')
const escape = text => text.replaceAll('&', '&amp;').replaceAll('<', '&lt;')
  .replaceAll('>', '&gt;').replaceAll('"', '&quot;').replaceAll("'", '&#39;')

function page(nonce, body, script = '') {
  return `<!doctype html>
<html lang="zh-CN">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width,initial-scale=1,viewport-fit=cover">
  <meta name="format-detection" content="telephone=no,email=no,address=no">
  <title>周末来信 · 链记</title>
  <link rel="icon" type="image/png" href="/images/plate.png">
  <style nonce="${nonce}">${style}</style>
</head>
<body><main>${body}</main>${script ? `<script nonce="${nonce}">${script}</script>` : ''}</body>
</html>`
}

function item({ image, name, reason, question, sources }, i, route) {
  const spoken = `第 ${i + 1} ${route ? '站' : '家'}，${escape(name)}`
  const number = i < 20 ? String.fromCodePoint(0x2460 + i) : (i + 1) + '.'
  const heading = `<h2 aria-label="${spoken}">${number} ${escape(name)}</h2>`
  const evidence = sources.map(({ label, url }) => {
    const host = new URL(url).hostname
    const pin = host.endsWith('dianping.com') || host === 'dpurl.cn'
    const icon = pin
      ? '<path d="M19 10c0 5-7 11-7 11s-7-6-7-11a7 7 0 1 1 14 0Z"/><circle cx="12" cy="10" r="2.5"/>'
      : '<path d="M3 20 16 7M8 15Q4 6 21 3q-1 16-13 12Z M4 19q-4-2-3-8 6 2 3 8Z"/>'
    const destination = label === host ? '' : `<small>${host}</small>`
    return `<a href="${escape(url)}" target="_blank" rel="noopener noreferrer nofollow"
        aria-label="${label === host ? '' : escape(label) + '，'}前往 ${host}，在新窗口打开">
        <svg viewBox="0 0 24 24" aria-hidden="true">${icon}</svg>
        <span>${escape(label)}${destination}</span>
        <b aria-hidden="true">↗</b></a>`
  }).join('')
  return `<li class="${image ? 'illustrated' : ''}">
    ${image ? `<img src="/images/${image}.${image === 'plate' ? 'png' : 'jpg'}" decoding="async" ${i > 1 ? 'loading="lazy"' : ''} alt="">` : ''}
    ${heading}
    ${reason ? `<p>${escape(reason)}</p>` : ''}
    ${question ? `<p>${escape(question)}</p>` : ''}
    ${sources.length ? `<details>
      <summary aria-label="${spoken}，${sources.length} 条依据"><span class="show">看依据</span><span class="hide">收起依据</span> · ${sources.length}</summary>
      <div class="sources">${evidence}<small>是否需要登录由原平台决定</small></div>
    </details>` : ''}
  </li>`
}

export function reader(nonce, id, { title, version, mode, items }, expiresAt) {
  const expiry = new Date(expiresAt).toISOString()
  const prompt = mode === 'route' ? '按编号依次出发'
    : items.length === 1 ? '这次的去处' : '看中哪家，回群说编号就好'
  return page(nonce, `
    <header>
      <img alt="" src="/images/plate.png">
      <div><h1>${escape(title)}</h1><p>${prompt}</p></div>
    </header>
    <ol role="list">${items.map((entry, index) => item(entry, index, mode === 'route')).join('')}</ol>
    <footer>
      <p>第 ${version} 版 · W${version} · 持链接可看，可转发</p>
      <p><time datetime="${expiry}">${expiry.slice(0,19).replace('T', ' ')} UTC</time> 失效</p>
      <details>
        <summary>投诉与帮助</summary>
        <p>网页无法使用时，可以请发起人复制这一版的编号文字。若内容侵权、不当或已丢失撤回权限，可提交给管理员核查。</p>
        <form method="post" action="/s/${id}/report">
          <button type="submit">提交投诉，申请下架</button>
        </form>
      </details>
    </footer>`, `
    const time = document.querySelector('time')
    time.textContent = new Date(time.dateTime).toLocaleString('zh-CN', { hour12: false, timeZoneName: 'short' })
    const disclosures = Array.from(document.querySelectorAll('li details'))
    for (const details of disclosures) {
      const summary = details.querySelector('summary')
      const content = details.querySelector('.sources')
      let motion
      summary.addEventListener('click', event => {
        if (!content.animate || matchMedia('(prefers-reduced-motion: reduce)').matches) return
        event.preventDefault()
        const opening = !details.open || motion?.closing === true
        const from = details.open ? content.getBoundingClientRect().height : 0
        motion?.cancel()
        details.open = true
        motion = content.animate([
          { height: from + 'px' }, { height: opening ? content.scrollHeight + 'px' : '0px' }
        ], { duration: 160, easing: 'ease-out' })
        motion.closing = !opening
        motion.onfinish = () => {
          details.open = opening
          motion = null
        }
      })
    }

    // Keep only positions, never content. A fresh request must succeed before
    // showing a page restored from history or returning from an external tab.
    if (Array.isArray(history.state?.rows)) {
      for (const index of history.state.rows) {
        if (disclosures[index]) disclosures[index].open = true
      }
      scrollTo(0, history.state.y)
    }
    function remember() {
      if (document.body.hidden) return
      try {
        history.replaceState({
          rows: disclosures.flatMap((d, i) => d.open ? [i] : []), y: scrollY
        }, '')
      } catch {
        // Some embedded browsers restrict history updates during navigation.
        // Conceal the previous page even if its position cannot be restored.
      }
    }
    document.addEventListener('toggle', remember, true)
    addEventListener('scrollend', remember)
    function conceal() {
      remember()
      document.body.hidden = true
    }
    // A single restoration can emit both pageshow and visibilitychange.
    let reloading = false
    function revalidate() {
      if (reloading) return
      reloading = true
      location.reload()
    }
    addEventListener('pagehide', conceal)
    addEventListener('pageshow', e => { if (e.persisted) revalidate() })
    document.addEventListener('visibilitychange', () => {
      if (document.hidden) conceal()
      else if (document.body.hidden) revalidate()
    })`)
}

export function expired(nonce) {
  return page(nonce, `
    <section>
      <img src="/images/mascot.png" alt="">
      <h1>这份清单已失效</h1>
      <p>可以请发起人重新分享</p>
      <button type="button">关闭页面</button>
      <p id="hint" role="status"></p>
    </section>`, `
    document.querySelector('button').onclick = () => {
      if (history.length > 1) history.back()
      else window.close()
      document.getElementById('hint').textContent = '也可以用浏览器的关闭按钮返回'
    }`)
}

export function reported(nonce, id) {
  return page(nonce, `<section>
    <h1>已收到投诉</h1><p>管理员将核查这份清单。</p>
    <a href="/s/${id}">返回清单</a>
  </section>`)
}

export function unavailable(path) {
  const target = path.match(/^\/s\/[A-Za-z0-9_-]{24}/)?.[0]
  return page('retry', `<section><h1>暂时打不开</h1>
    <p>可以请发起人复制这一版的编号文字。</p>
    ${target ? `<a href="${target}">重试</a>` : ''}
  </section>`)
}
