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
  // Captura líneas que empiezan con \t O líneas completamente vacías,
  // siempre que el bloque en conjunto comience con al menos una línea tabulada.
  // Esto permite líneas en blanco dentro del bloque indentado.
  const divPattern = /^\[([#.][\w.\-#]*)\]\n((?:(?:\t[^\n]*)|\n)*)/gm
 
  text = text.replace(divPattern, (_, selector, indentedContent) => {
    const { id, classes } = parseSelector(selector)
 
    // Quitar la última línea vacía que el patrón puede capturar como separador
    const trimmed = indentedContent.replace(/\n$/, "")
    const inner = process(dedent(trimmed))
 
    const idAttr = id ? ` id="${id}"` : ""
    const classAttr = classes.length ? ` class="${classes.join(" ")}"` : ""
    return `<div${idAttr}${classAttr}>${inner}</div>`
  })
 
  // marked necesita que el HTML inline no sea escapado.
  // Con la opción por defecto ya lo respeta, pero se hace explícito.
  return marked(text)
}