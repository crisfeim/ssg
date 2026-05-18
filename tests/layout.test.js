import { test, expect } from "bun:test"
import { renderLayout } from "../layout.js"

test("renderiza contenido en article", () => {
  const html = renderLayout({ content: "<p>Hello</p>" })
  expect(html).toContain("<article>")
  expect(html).toContain("<p>Hello</p>")
})

test("Header va antes de main", () => {
  const html = renderLayout({ content: "<p>Hello</p>", slots: { Header: "<h1>My Blog</h1>" } })
  expect(html.indexOf("<header>")).toBeLessThan(html.indexOf("<main>"))
  expect(html).toContain("<header><h1>My Blog</h1></header>")
})

test("Pagefoot va dentro de article después del content", () => {
  const html = renderLayout({ content: "<p>Hello</p>", slots: { Pagefoot: "<p>© 2025</p>" } })
  expect(html.indexOf("<p>Hello</p>")).toBeLessThan(html.indexOf("<footer><p>© 2025</p></footer>"))
  expect(html.indexOf("<footer>")).toBeLessThan(html.indexOf("</article>"))
})

test("omite slots no definidos", () => {
  const html = renderLayout({ content: "<p>Hello</p>" })
  expect(html).not.toContain("<header>")
  expect(html).not.toContain("<footer>")
})

test("incluye css y js en scope", () => {
  const html = renderLayout({ content: "<p>Hello</p>", css: ["blog/style.css"], js: ["blog/greeting.js"] })
  expect(html).toContain('<link rel="stylesheet" href="/blog/style.css">')
  expect(html).toContain('<script src="/blog/greeting.js">')
})
