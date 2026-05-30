// Walker_test.res
open BunTest
open FileSystem

let tmp = join(importMetaDir, "tmp-test")
let createEmptyFileAtTmp = path => writeFileSync(join(tmp, path), "")

beforeAll(() => {
  mkdirSync(join(tmp, "src/blog/some-article"), {"recursive": true})

  createEmptyFileAtTmp("src/index.md")
  createEmptyFileAtTmp("src/global.css")
  createEmptyFileAtTmp("src/global.js")
  createEmptyFileAtTmp("src/Layout.van.js")

  createEmptyFileAtTmp("src/blog/style.css")
  createEmptyFileAtTmp("src/blog/greeting.js")
  createEmptyFileAtTmp("src/blog/Lib.van.js")
  createEmptyFileAtTmp("src/blog/index.md")

  createEmptyFileAtTmp("src/blog/some-article/style.css")
  createEmptyFileAtTmp("src/blog/some-article/Counter.van.js")
  createEmptyFileAtTmp("src/blog/some-article/index.md")
})

afterAll(() => rmSync(tmp, {"recursive": true, "force": true}))

test("walker retrieves all scoped files for a nested article", () => {
  let src = join(tmp, "src")
  let path_article = join(tmp, "src/blog/some-article/index.md")
  let result = Walker.walk(path_article, src)

  expect(result.css)->toEqual([
    join(tmp, "src/global.css"),
    join(tmp, "src/blog/style.css"),
    join(tmp, "src/blog/some-article/style.css"),
  ])

  expect(result.js)->toEqual([join(tmp, "src/global.js"), join(tmp, "src/blog/greeting.js")])

  expect(result.components)->toEqual([
    join(tmp, "src/Layout.van.js"),
    join(tmp, "src/blog/Lib.van.js"),
    join(tmp, "src/blog/some-article/Counter.van.js"),
  ])
})

test("walker retrieves only high level scope files for a non-nested page", () => {
  let src = join(tmp, "src")
  let pagePath = join(tmp, "src/blog/index.md")
  let result = Walker.walk(pagePath, src)

  expect(result.css)->toEqual([join(tmp, "src/global.css"), join(tmp, "src/blog/style.css")])

  expect(result.js)->toEqual([join(tmp, "src/global.js"), join(tmp, "src/blog/greeting.js")])

  expect(result.components)->toEqual([
    join(tmp, "src/Layout.van.js"),
    join(tmp, "src/blog/Lib.van.js"),
  ])
})


test("walker retrieves root scope files for a page at root level", () => {
  let src = join(tmp, "src")
  let pagePath = join(tmp, "src/index.md")
  let result = Walker.walk(pagePath, src)
  expect(result.css)->toEqual([join(tmp, "src/global.css")])
  expect(result.js)->toEqual([join(tmp, "src/global.js")])
  expect(result.components)->toEqual([join(tmp, "src/Layout.van.js")])
})
