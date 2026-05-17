/**
 * Slots disponibles, su tag HTML y su posición en el layout.
 */

 /**
  * Slots disponibles, su tag HTML y su posición en el layout.
  */

  export function renderLayout({ content, slots = {}, css = [], js = [], clientScript = "" }) {
    const styles = css.map(path => `<link rel="stylesheet" href="/${path}">`).join("\n  ")
    const scripts = js.map(path => `<script src="/${path}"></script>`).join("\n  ")
    const s = (name, tag) => slots[name] ? `<${tag}>${slots[name]}</${tag}>` : ""

    return `<!DOCTYPE html>
  <html lang="en">
  <head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    ${styles}
  </head>
  <body>
    ${s("Header", "header")}
    <main>
      <article>
        ${s("Pagehead", "div")}
        ${content}
        ${s("Pagefoot", "footer")}
      </article>
    </main>
    ${s("Footer", "footer")}
    ${scripts}
    ${clientScript}
    <script id="__hmr__">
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

          if (!cur) {
            current.appendChild(inc.cloneNode(true))
            ci++
            continue
          }

          if (cur.nodeType !== inc.nodeType || cur.nodeName !== inc.nodeName) {
            current.replaceChild(inc.cloneNode(true), cur)
            ci++
            continue
          }

          morph(cur, inc)
          ci++
        }

        while (ci < curChildren.length) {
          current.removeChild(curChildren[ci])
          ci++
        }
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
              // Para externos: añadir timestamp para forzar re-fetch sin caché
              s.src = inc.src.split('?')[0] + '?' + Date.now()
              s.onload = resolve
              s.onerror = resolve
            } else {
              // Para inline: envolver en IIFE para evitar colisiones de scope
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
        } catch(err) {
          alert('fetch error: ' + err.message)
          return
        }

        // CSS diff
        const currentLinks = new Map(
          [...document.querySelectorAll('link[rel=stylesheet]')]
            .map(l => [l.getAttribute('href').split('?')[0], l])
        )
        const incomingHrefs = new Set(
          [...doc.querySelectorAll('link[rel=stylesheet]')]
            .map(l => l.getAttribute('href').split('?')[0])
        )
        currentLinks.forEach((el, href) => {
          if (!incomingHrefs.has(href)) el.remove()
        })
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

        // Morph
        const curArticle = document.querySelector('article')
        const incArticle = doc.querySelector('article')
        if (curArticle && incArticle) morph(curArticle, incArticle)

        for (const sel of ['header', 'footer']) {
          const cur = document.querySelector(sel)
          const inc = doc.querySelector(sel)
          if (cur && inc) morph(cur, inc)
        }

        // Re-ejecutar scripts (componentes actualizados)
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
        if (sse.readyState === EventSource.CLOSED) {
          window.__hmr_active__ = false
        }
      }
    })()
    </script>
  </body>
  </html>`
  }
