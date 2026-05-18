import { test, expect } from "bun:test"
import { process } from "../preprocessor.js"

test("div con id", () => {
  const html = process("[#hero]\n\tHello\n")
  expect(html).toContain('<div id="hero">')
  expect(html).toContain("Hello")
})

test("div con clase", () => {
  const html = process("[.highlight]\n\tHello\n")
  expect(html).toContain('<div class="highlight">')
})

test("div con id y clases múltiples", () => {
  const html = process("[#about.selected.some]\n\tabout section\n")
  expect(html).toContain('<div id="about" class="selected some">')
})

test("div anidado", () => {
  const html = process("[#outer]\n\t[#inner]\n\t\tHello\n")
  expect(html).toContain('<div id="outer">')
  expect(html).toContain('<div id="inner">')
  expect(html).toContain("Hello")
})

test("markdown dentro del div se parsea", () => {
  const html = process("[#hero]\n\t# My Title\n")
  expect(html).toContain('<div id="hero">')
  expect(html).toContain("<h1>My Title</h1>")
})

test("markdown fuera del div se parsea", () => {
  const html = process("# Title\n\n[#hero]\n\tHello\n")
  expect(html).toContain("<h1>Title</h1>")
  expect(html).toContain('<div id="hero">')
})
