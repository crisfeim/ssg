import { test, expect } from "bun:test"
import { parseShortcodes, processShortcodes } from "../parser.js"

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

test("no parsea links de markdown como shortcodes", () => {
  const result = parseShortcodes("[Some](https://example.com)")
  expect(result).toHaveLength(0)
})

test("no parsea arrays en codeblocks como shortcodes", () => {
  const result = parseShortcodes("```swift\nlet some = [Array]()\n```")
  expect(result).toHaveLength(0)
})

test("no parsea shortcodes dentro de codeblock inline", () => {
  const result = parseShortcodes("texto `[counter]` texto")
  expect(result).toHaveLength(0)
})

test("parsea props con sintaxis :", () => {
  const result = parseShortcodes("[Image src:@shared/media/heart.jpeg]")
  expect(result[0].props).toEqual({ src: "@shared/media/heart.jpeg" })
})

test("parsea props con espacios con sintaxis :", () => {
  const result = parseShortcodes("[Image alt:Sagrado corazón de Jesús]")
  expect(result[0].props).toEqual({ alt: "Sagrado corazón de Jesús" })
})

test("parsea múltiples props con sintaxis :", () => {
  const result = parseShortcodes("[Image src:@shared/media/heart.jpeg alt:Sagrado corazón]")
  expect(result[0].props).toEqual({ src: "@shared/media/heart.jpeg", alt: "Sagrado corazón" })
})

test("parsea props multilínea con sintaxis :", () => {
  const result = parseShortcodes("[image\n    src:@shared/media/heart.jpeg\n    alt:Sagrado corazón\n]")
  expect(result[0].props).toEqual({ src: "@shared/media/heart.jpeg", alt: "Sagrado corazón" })
})

test("no parsea links de markdown dentro de bloques indentados como shortcodes", () => {
  const input = `[#work]\n    - [SmartWifi](https://apps.apple.com)\n    - [Vivo](https://apps.apple.com)`
  const result = parseShortcodes(input)
  expect(result.find(r => r.name === "SmartWifi")).toBeUndefined()
  expect(result.find(r => r.name === "Vivo")).toBeUndefined()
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

test("no parsea links markdown multilínea como shortcodes", () => {
  const input = `- [SmartWifi](https://apps.apple.com)\n[#next]\n    content`
  const result = parseShortcodes(input)
  expect(result.find(r => r.name === "SmartWifi")).toBeUndefined()
})
