open BunTest

@module("fs") external mkdirSync: (string, {..}) => unit = "mkdirSync"
@module("fs") external writeFileSync: (string, string) => unit = "writeFileSync"
@module("fs") external rmSync: (string, {..}) => unit = "rmSync"
@module("path") external join: (string, string) => string = "join"
@val external importMetaDir: string = "import.meta.dir"

let tmp = join(importMetaDir, "tmp-components-test")

beforeAll(() => {
  mkdirSync(tmp, {"recursive": true})
  writeFileSync(join(tmp, "Lib.van.js"), `
    import miniVan from "mini-van-plate/van-plate"
    const { p, h1 } = miniVan.tags
    export const Header = () => h1("My Blog")
    export const Hello = ({ name = "world" }) => p("Hello " + name)
    Hello.dynamic = false
  `)
  writeFileSync(join(tmp, "Counter.van.js"), `
    export const Counter = ({ start = "0" }) => {
      const count = van.state(Number(start))
      const { span, button } = van.tags
      return span(count, button({ onclick: () => count.val++ }, "+"))
    }
    Counter.dynamic = true
  `)
})

afterAll(() => rmSync(tmp, {"recursive": true, "force": true}))

testAsync("detectects reserved slots correctly", async () => {
  let {slots, components} = await Components.loadComponents([join(tmp, "Lib.van.js")])
  expect(Dict.keysToArray(slots))->toContain("Header")
  expect(Dict.keysToArray(components))->toContain("Hello")
  expect(Dict.keysToArray(components))->not_->toContain("Header")
})

testAsync("dynamic components are parsed as components and not slots", async () => {
    let {slots, components} = await Components.loadComponents([join(tmp, "Counter.van.js")])
    expect(Dict.keysToArray(components))->toContain("Counter")
    expect(Dict.keysToArray(slots))->not_->toContain("Counter")
})

testAsync("renderSlots returns correct HTML string", async () => {
    let {slots, _} = await Components.loadComponents([join(tmp, "Lib.van.js")])
    let rendered = Components.renderSlots(slots)
    expect(Dict.getUnsafe(rendered, "Header"))->toBe("<h1>My Blog</h1>")
})
