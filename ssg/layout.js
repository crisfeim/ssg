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
  <script>
  new EventSource('/reload').onmessage = (e) => {
    if (e.data === 'css') {
      document.querySelectorAll('link[rel=stylesheet]').forEach(link => {
        link.href = link.href.split('?')[0] + '?' + Date.now()
      })
    } else if (e.data) {
        location.href = e.data
    } else {
        location.reload()
    }
  }
  </script>
</body>
</html>`
}
