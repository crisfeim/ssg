import { marked } from "marked"
import markedFootnote from "marked-footnote"

marked.use(markedFootnote())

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
 * Detecta si una línea es un selector de bloque: [#id], [.class], [#id.class], etc.
 * NO matchea shortcodes [counter start="5"] ni links [text](url)
 */
function isBlockSelector(line) {
  return /^\s*\[([#.][\w.\-#]*)\]\s*$/.test(line)
}

function extractSelector(line) {
  return line.trim().slice(1, -1)
}

/**
 * Nivel de indentación: tabs y pares de espacios cuentan como 1 unidad.
 */
function indentLevel(line) {
  const match = line.match(/^(\s*)/)
  const indent = match[1]
  let spaces = 0
  for (const ch of indent) spaces += ch === "\t" ? 2 : 1
  return Math.floor(spaces / 2)
}

function baseIndent(lines) {
  const nonEmpty = lines.filter(l => l.trim() !== "")
  if (nonEmpty.length === 0) return 0
  return Math.min(...nonEmpty.map(indentLevel))
}

/**
 * Elimina n unidades de indentación (cada unidad = 1 tab o 2 espacios)
 */
function dedentLines(lines, n) {
  const charsToRemove = n * 2 // en términos de espacios equivalentes
  return lines.map(line => {
    if (line.trim() === "") return ""
    let removed = 0
    let i = 0
    while (i < line.length && removed < charsToRemove) {
      if (line[i] === "\t") { removed += 2; i++ }
      else if (line[i] === " ") { removed += 1; i++ }
      else break
    }
    return line.slice(i)
  })
}

/**
 * Parser línea a línea. Devuelve árbol de nodos:
 *   { type: "block", selector, children }
 *   { type: "text", lines }
 */
function parseBlocks(lines, currentIndent) {
  const nodes = []
  let i = 0

  while (i < lines.length) {
    const line = lines[i]

    if (isBlockSelector(line)) {
      const selector = extractSelector(line)
      const selectorIndent = indentLevel(line)
      i++

      const blockLines = []
      while (i < lines.length) {
        const next = lines[i]
        // Línea no vacía con indentación <= al selector: cierra el bloque
        if (next.trim() !== "" && indentLevel(next) <= selectorIndent) break
        blockLines.push(next)
        i++
      }

      // Quitar trailing blank lines
      while (blockLines.length && blockLines[blockLines.length - 1].trim() === "") {
        blockLines.pop()
      }

      const base = baseIndent(blockLines)
      const dedented = dedentLines(blockLines, base)

      nodes.push({
        type: "block",
        selector,
        children: parseBlocks(dedented, 0),
      })
    } else {
      const textLines = []
      while (i < lines.length && !isBlockSelector(lines[i])) {
        textLines.push(lines[i])
        i++
      }
      if (textLines.some(l => l.trim() !== "")) {
        nodes.push({ type: "text", lines: textLines })
      }
    }
  }

  return nodes
}

function renderNodes(nodes) {
  return nodes.map(node => {
    if (node.type === "text") {
      return marked(node.lines.join("\n"))
    }
    const { id, classes } = parseSelector(node.selector)
    const idAttr = id ? ` id="${id}"` : ""
    const classAttr = classes.length ? ` class="${classes.join(" ")}"` : ""
    const inner = renderNodes(node.children)
    return `<div${idAttr}${classAttr}>${inner}</div>`
  }).join("")
}

export function process(text) {
  const lines = text.split("\n")
  const nodes = parseBlocks(lines, 0)
  return renderNodes(nodes)
}
