import miniVan from "mini-van-plate/van-plate"

/**
 * Parser de markdown mínimo.
 * Convierte headings, bold, italic y párrafos a HTML.
 */
export function parseMarkdown(md) {
  return md
    .replace(/^### (.+)$/gm, "<h3>$1</h3>")
    .replace(/^## (.+)$/gm, "<h2>$1</h2>")
    .replace(/^# (.+)$/gm, "<h1>$1</h1>")
    .replace(/\*\*(.+?)\*\*/g, "<strong>$1</strong>")
    .replace(/_(.+?)_/g, "<em>$1</em>")
    .replace(/^(?!<[h|d])(.+)$/gm, "<p>$1</p>")
    .replace(/<p><\/p>/g, "")
}

/**
 * Parsea shortcodes del tipo [name param="value" ...] en el HTML.
 * Devuelve array de { raw, name, props }
 */
export function parseShortcodes(html) {
  const results = []
  const re = /\[([a-z][a-z0-9-]*)([^\]]*)\]/gi
  let match
  while ((match = re.exec(html)) !== null) {
    const raw = match[0]
    const name = match[1]
    const propsStr = match[2].trim()
    const props = {}
    const propRe = /([a-z][a-z0-9-]*)="([^"]*)"/gi
    let pm
    while ((pm = propRe.exec(propsStr)) !== null) {
      props[pm[1]] = pm[2]
    }
    results.push({ raw, name, props })
  }
  return results
}

/**
 * Dado el HTML con shortcodes y el objeto de componentes disponibles,
 * sustituye los shortcodes estáticos por su HTML renderizado
 * y los dinámicos por placeholders con data attributes.
 *
 * Devuelve { html, dynamicComponents }
 * donde dynamicComponents es un array de nombres de componentes dinámicos usados.
 */
export function processShortcodes(html, components) {
  globalThis.van = miniVan

  const shortcodes = parseShortcodes(html)
  const dynamicComponents = []

  for (const { raw, name, props } of shortcodes) {
    const key = Object.keys(components).find(
      k => k.toLowerCase() === name.replace(/-/g, "").toLowerCase()
    )
    if (!key) {
      console.warn(`Component not found: ${name}`)
      continue
    }
    const comp = components[key]

    if (comp.dynamic) {
      const dataAttrs = Object.entries(props)
        .map(([k, v]) => `data-${k}="${v}"`)
        .join(" ")
      html = html.replace(raw, `<div data-component="${name}" ${dataAttrs}></div>`)
      if (!dynamicComponents.includes(name)) dynamicComponents.push(name)
    } else {
      const result = comp(props)
      html = html.replace(raw, typeof result === "string" ? result : result.render())
    }
  }

  return { html, dynamicComponents }
}