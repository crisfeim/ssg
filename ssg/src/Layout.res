// Renders the full HTML page shell, injecting CSS links, JS scripts,
// client-side component hydration, and the HMR dev-server script.

type options = {
    content: string,
    slots: Dict.t<string>,
    css: array<string>,
    js: array<string>,
    clientScript: string,
    isServing: bool
}

let make = (slots: Dict.t<string>, ~tag: string, ~slot: string): string =>
  switch Dict.get(slots, slot) {
  | None => ""
  | Some(inner) => `<${tag}>${inner}</${tag}>`
  }

let hmr: string = `
(() => {
  if (window.__hmr_active__) return
  window.__hmr_active__ = true

  function morph(current, incoming) {
    const inAttrs = incoming.attributes ?? []
    const curAttrs = current.attributes ?? []
    for (const { name, value } of inAttrs) {
      if (current.getAttribute?.(name) !== value) current.setAttribute?.(name, value)
    }
    for (const { name } of [...(curAttrs ?? [])]) {
      if (!incoming.hasAttribute?.(name)) current.removeAttribute?.(name)
    }
    if (incoming.nodeType === Node.TEXT_NODE) {
      if (current.textContent !== incoming.textContent) current.textContent = incoming.textContent
      return
    }
    const curChildren = [...current.childNodes]
    const incChildren = [...incoming.childNodes]
    let ci = 0
    for (let ii = 0; ii < incChildren.length; ii++) {
      const inc = incChildren[ii]
      const cur = curChildren[ci]
      if (!cur) { current.appendChild(inc.cloneNode(true)); ci++; continue }
      if (cur.nodeType !== inc.nodeType || cur.nodeName !== inc.nodeName) {
        current.replaceChild(inc.cloneNode(true), cur); ci++; continue
      }
      morph(cur, inc)
      ci++
    }
    while (ci < curChildren.length) { current.removeChild(curChildren[ci]); ci++ }
  }

  function mountDynamicComponents() {
    document.querySelectorAll('[data-component]').forEach(el => {
      if (el.children.length > 0) return
      const name = el.dataset.component
      const props = Object.fromEntries(
        Object.entries(el.dataset).filter(([k]) => k !== 'component')
      )
      const comp = window.__registry__?.[name]
      if (comp) van.add(el, comp(props))
    })
  }

  async function execScripts(scripts) {
    for (const inc of scripts) {
      await new Promise((resolve) => {
        const s = document.createElement('script')
        if (inc.src) {
          s.src = inc.src.split('?')[0] + '?' + Date.now()
          s.onload = resolve; s.onerror = resolve
        } else {
          s.textContent = '(()=>{ ' + inc.textContent + ' })()'
          resolve()
        }
        document.body.appendChild(s)
      })
    }
  }

  async function applyUpdate(url) {
    const targetUrl = url || location.pathname
    const normalized = targetUrl.endsWith('/') ? targetUrl : targetUrl + '/'
    let doc
    try {
      const res = await fetch(normalized)
      const html = await res.text()
      doc = new DOMParser().parseFromString(html, 'text/html')
      doc.querySelectorAll('img[src], source[src], img[srcset]').forEach(el => {
        const attr = el.hasAttribute('srcset') ? 'srcset' : 'src'
        const val = el.getAttribute(attr)
        if (val && !val.startsWith('/') && !val.startsWith('http')) {
          el.setAttribute(attr, new URL(val, location.origin + normalized).pathname)
        }
      })
    } catch(err) { alert('fetch error: ' + err.message); return }

    const currentLinks = new Map(
      [...document.querySelectorAll('link[rel=stylesheet]')]
        .map(l => [l.getAttribute('href').split('?')[0], l])
    )
    const incomingHrefs = new Set(
      [...doc.querySelectorAll('link[rel=stylesheet]')]
        .map(l => l.getAttribute('href').split('?')[0])
    )
    currentLinks.forEach((el, href) => { if (!incomingHrefs.has(href)) el.remove() })
    const cssLoads = []
    doc.querySelectorAll('link[rel=stylesheet]').forEach(inc => {
      const href = inc.getAttribute('href').split('?')[0]
      if (!currentLinks.has(href)) {
        const link = document.createElement('link')
        link.rel = 'stylesheet'
        link.href = href + '?' + Date.now()
        cssLoads.push(new Promise(r => { link.onload = r; link.onerror = r }))
        document.head.appendChild(link)
      }
    })
    await Promise.all(cssLoads)

    const curArticle = document.querySelector('article')
    const incArticle = doc.querySelector('article')
    if (curArticle && incArticle) morph(curArticle, incArticle)
    for (const sel of ['header', 'footer']) {
      const cur = document.querySelector(sel)
      const inc = doc.querySelector(sel)
      if (cur && inc) morph(cur, inc)
    }

    document.querySelectorAll('body > script:not([id="__hmr__"])').forEach(s => s.remove())
    await execScripts([...doc.querySelectorAll('body > script:not([id="__hmr__"])')])
    mountDynamicComponents()

    if (url && url !== location.pathname) {
      window.scrollTo(0, 0)
      history.pushState({}, '', normalized)
    }
  }

  const sse = new EventSource('/reload')
  sse.onmessage = async (e) => {
    const url = e.data.trim()
    if (url === 'css') {
      document.querySelectorAll('link[rel=stylesheet]').forEach(link => {
        link.href = link.href.split('?')[0] + '?' + Date.now()
      })
    } else {
      await applyUpdate(url)
    }
  }
  sse.onerror = () => {
    if (sse.readyState === EventSource.CLOSED) window.__hmr_active__ = false
  }
})()
`
let hmrScript = `<script id="__hmr__">${hmr}</script>`

let render = ({content, slots, css, js, clientScript, isServing}: options): string => {
  let styles = css
    ->Array.map(path => `<link rel="stylesheet" href="/${path}">`)
    ->Array.join("\n")

  let scripts = js
    ->Array.map(path => `<script src="/${path}"></script>`)
    ->Array.join("\n")

  let header   = slots->make(~tag="header", ~slot="Header")
  let pagehead = slots->make(~tag="div"   , ~slot="Pagehead")
  let pagefoot = slots->make(~tag="footer", ~slot="Pagefoot")
  let footer   = slots->make(~tag="footer", ~slot="Footer")

  let hmrScript = isServing ? hmrScript : ""

  `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1" />
  ${styles}
</head>
<body>
  ${header}
  <main>
    <article>
      ${pagehead}
      ${content}
      ${pagefoot}
    </article>
  </main>
  ${footer}
  ${scripts}
  ${clientScript}
  ${hmrScript}
</body>
</html>`
}
