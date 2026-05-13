import { marked } from "marked"

/**
 * Parsea un selector tipo #id.class1.class2 o .class1.class2
 * Devuelve { id, classes }
 */
function parseSelector(selector) {
  const id = (selector.match(/#([a-z][a-z0-9-_]*)/) ?? [])[1] ?? null
  const classes = (selector.match(/\.([a-z][a-z0-9-_]*)/g) ?? []).map(c => c.slice(1))
  return { id, classes }
}

/**
 * Elimina un nivel de indentación (un tab) de cada línea
 */
function dedent(text) {
  return text.replace(/^\t/gm, "")
}

/**
 * Procesa el texto recursivamente:
 * 1. Detecta bloques [#id.class] + contenido indentado con tabs
 * 2. Procesa recursivamente el contenido de cada bloque
 * 3. Pasa el resultado a marked
 */
export function process(text) {
  // Detecta [#id.class] o [.class] seguido de líneas indentadas con tab
  const divPattern = /^\[([#.][\w.\-#]*)\]\n?((?:\t.+\n?)*)/gm

  text = text.replace(divPattern, (_, selector, indentedContent) => {
    const { id, classes } = parseSelector(selector)
    const inner = process(dedent(indentedContent))

    const idAttr = id ? ` id="${id}"` : ""
    const classAttr = classes.length ? ` class="${classes.join(" ")}"` : ""
    return `<div${idAttr}${classAttr}>${inner}</div>`
  })

  return marked(text)
}