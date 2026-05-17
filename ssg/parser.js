import miniVan from "mini-van-plate/van-plate"


/**
 * Parsea shortcodes del tipo [name param="value" ...] en el HTML.
 * Devuelve array de { raw, name, props }
 */
 export function parseShortcodes(text) {
   // Normalizar shortcodes multilínea a una línea
   const normalized = text.replace(/\[([A-Za-z][A-Za-z0-9-]*)\n([\s\S]*?)\]/g, (_, name, body) => {
     const props = body.split("\n").map(l => l.trim()).filter(Boolean).join(" ")
     return `[${name} ${props}]`
   })

   const stripped = normalized
     .replace(/```[\s\S]*?```/g, "")
     .replace(/`[^`]*`/g, "")

   const results = []
   const re = /\[([A-Za-z][A-Za-z0-9-]*)([^\]]*)\](?!\()/g
   let match
   while ((match = re.exec(stripped)) !== null) {
     const raw = match[0]
     const name = match[1]
     const propsStr = match[2].trim()
     const props = {}

     const quotedRe = /([a-z][a-z0-9-]*)="([^"]*)"/gi
     let pm
     while ((pm = quotedRe.exec(propsStr)) !== null) {
       props[pm[1]] = pm[2]
     }

     if (Object.keys(props).length === 0) {
       const colonRe = /([a-z][a-z0-9-]*):([^]*?)(?=\s+[a-z][a-z0-9-]*:|$)/gi
       let cm
       while ((cm = colonRe.exec(propsStr)) !== null) {
         props[cm[1]] = cm[2].trim()
       }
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
 * donde dynamicComponents es un array de nombres de componentes dinámicos usados, necesario para hidratralos
 * posteriormente desde el cliente.
 */
export function processShortcodes(html, components) {
  globalThis.van = miniVan

  const shortcodes = parseShortcodes(html)
  const dynamicComponents = []

  for (const { raw, name, props } of shortcodes) {
    const comp = getComponent(name, components)
    if (!comp) {
      console.warn(`Component not found: ${name}`)
      continue
    }

    if (comp.dynamic) {
      html = html.replace(raw, makeDataComponent(name, props))
      if (!dynamicComponents.includes(name)) dynamicComponents.push(name)
    } else {
      html = html.replace(raw, comp(props).render())
    }
  }

  return { html, dynamicComponents }
}

const makeDataComponent = (name, props) => {
    const dataAttrs = Object.entries(props)
      .map(([k, v]) => `data-${k}="${v}"`)
      .join(" ")

    return `<div data-component="${name}" ${dataAttrs}></div>`
}

const getComponent = (name, components) => {
    const key = Object.keys(components).find(
      k => k.toLowerCase() === name.replace(/-/g, "").toLowerCase()
    )
    return components[key]
}
