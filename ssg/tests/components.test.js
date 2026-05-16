import { test, expect, beforeAll, afterAll } from "bun:test"
import { mkdirSync, writeFileSync, rmSync } from "fs"
import { join } from "path"
import { loadComponents, renderSlots } from "../components.js"

const TMP = join(import.meta.dir, "tmp-components-test")

beforeAll(() => {
  mkdirSync(TMP, { recursive: true })

  writeFileSync(join(TMP, "Lib.van.js"), `
    import miniVan from "mini-van-plate/van-plate"
    const { p, h1 } = miniVan.tags

    export const Header = () => h1("My Blog")
    export const Hello = ({ name = "world" }) => p("Hello " + name)
    Hello.dynamic = false
  `)

  writeFileSync(join(TMP, "Counter.van.js"), `
    export const Counter = ({ start = "0" }) => {
      const count = van.state(Number(start))
      const { span, button } = van.tags
      return span(count, button({ onclick: () => count.val++ }, "+"))
    }
    Counter.dynamic = true
  `)
})

afterAll(() => {
  rmSync(TMP, { recursive: true, force: true })
})

test("detecta slots reservados correctamente", async () => {
  const { slots, components } = await loadComponents([
    join(TMP, "Lib.van.js"),
  ])

  expect(Object.keys(slots)).toContain("Header")
  expect(Object.keys(components)).toContain("Hello")
  expect(Object.keys(components)).not.toContain("Header")
})

test("componentes dinámicos van a components, no a slots", async () => {
  const { slots, components } = await loadComponents([
    join(TMP, "Counter.van.js"),
  ])

  expect(Object.keys(components)).toContain("Counter")
  expect(components.Counter.dynamic).toBe(true)
  expect(Object.keys(slots)).not.toContain("Counter")
})

test("renderSlots devuelve HTML string", async () => {
  const { slots } = await loadComponents([join(TMP, "Lib.van.js")])
  const rendered = renderSlots(slots)

  expect(rendered.Header).toBe("<h1>My Blog</h1>")
})
