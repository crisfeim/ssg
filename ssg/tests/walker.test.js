import { test, expect, beforeAll, afterAll } from "bun:test"
import { mkdirSync, writeFileSync, rmSync } from "fs"
import { join } from "path"
import { walk } from "../walker.js"

const TMP = join(import.meta.dir, "tmp-test")

beforeAll(() => {
  // src/
  mkdirSync(join(TMP, "src/blog/some-article"), { recursive: true })

  writeFileSync(join(TMP, "src/global.css"), "")
  writeFileSync(join(TMP, "src/global.js"), "")
  writeFileSync(join(TMP, "src/Layout.van.js"), "")

  // src/blog/
  writeFileSync(join(TMP, "src/blog/style.css"), "")
  writeFileSync(join(TMP, "src/blog/greeting.js"), "")
  writeFileSync(join(TMP, "src/blog/Lib.van.js"), "")
  writeFileSync(join(TMP, "src/blog/index.md"), "")

  // src/blog/some-article/
  writeFileSync(join(TMP, "src/blog/some-article/style.css"), "")
  writeFileSync(join(TMP, "src/blog/some-article/Counter.van.js"), "")
  writeFileSync(join(TMP, "src/blog/some-article/index.md"), "")
})

afterAll(() => {
  rmSync(TMP, { recursive: true, force: true })
})

test("walker recoge archivos en orden jerárquico para un artículo nested", () => {
  const pagePath = join(TMP, "src/blog/some-article/index.md")
  const result = walk(pagePath, join(TMP, "src"))

  expect(result.css).toEqual([
    join(TMP, "src/global.css"),
    join(TMP, "src/blog/style.css"),
    join(TMP, "src/blog/some-article/style.css"),
  ])

  expect(result.js).toEqual([
    join(TMP, "src/global.js"),
    join(TMP, "src/blog/greeting.js"),
  ])

  expect(result.components).toEqual([
    join(TMP, "src/Layout.van.js"),
    join(TMP, "src/blog/Lib.van.js"),
    join(TMP, "src/blog/some-article/Counter.van.js"),
  ])
})

test("walker para un archivo en la raíz de src solo recoge archivos de ese nivel", () => {
  const pagePath = join(TMP, "src/blog/index.md")
  const result = walk(pagePath, join(TMP, "src"))

  expect(result.css).toEqual([
    join(TMP, "src/global.css"),
    join(TMP, "src/blog/style.css"),
  ])

  expect(result.js).toEqual([
    join(TMP, "src/global.js"),
    join(TMP, "src/blog/greeting.js"),
  ])

  expect(result.components).toEqual([
    join(TMP, "src/Layout.van.js"),
    join(TMP, "src/blog/Lib.van.js"),
  ])
})
