import { test, expect } from "bun:test"
import { parseMarkdown, parseShortcodes, processShortcodes } from "../parser.js"

// ── parseMarkdown ─────────────────────────────────────────────────────────

test("convierte headings", () => {
  expect(parseMarkdown("# Hello")).toContain("<h1>Hello</h1>")
  expect(parseMarkdown("## Hello")).toContain("<h2>Hello</h2>")
  expect(parseMarkdown("### Hello")).toContain("<h3>Hello</h3>")
})

test("convierte bold e italic", () => {
  expect(parseMarkdown("**bold**")).toContain("<strong>bold</strong>")
  expect(parseMarkdown("_italic_")).toContain("<em>italic</em>")
})

test("convierte párrafos", () => {
  expect(parseMarkdown("Hello world")).toContain("<p>Hello world</p>")
})

// ── parseShortcodes ───────────────────────────────────────────────────────

test("parsea shortcode sin props", () => {
  const result = parseShortcodes("<p>[counter]</p>")
  expect(result).toHaveLength(1)
  expect(result[0].name).toBe("counter")
  expect(result[0].props).toEqual({})
})

test("parsea shortcode con props", () => {
  const result = parseShortcodes('[hello name="world"]')
  expect(result[0].name).toBe("hello")
  expect(result[0].props).toEqual({ name: "world" })
})

test("parsea múltiples shortcodes", () => {
  const result = parseShortcodes('[hello name="world"] [counter start="5"]')
  expect(result).toHaveLength(2)
})

// ── processShortcodes ─────────────────────────────────────────────────────

const Hello = ({ name = "world" }) => {
  const { p } = van.tags
  const c = p("Hello " + name)
  return c
}

const Counter = ({ start = "0" }) => {
  const { span } = van.tags
  const c = span(start)
  return c
}

Hello.dynamic = false
Counter.dynamic = true

const components = { Hello, Counter }

test("sustituye componente estático por HTML", () => {
  const { html } = processShortcodes('<p>[hello name="world"]</p>', components)
  expect(html).toContain("<p>Hello world</p>")
})

test("sustituye componente dinámico por placeholder", () => {
  const { html, dynamicComponents } = processShortcodes('<p>[counter start="5"]</p>', components)
  expect(html).toContain('data-component="counter"')
  expect(html).toContain('data-start="5"')
  expect(dynamicComponents).toContain("counter")
})

test("deja el shortcode intacto si el componente no existe", () => {
  const { html } = processShortcodes("[unknown]", components)
  expect(html).toBe("[unknown]")
})
