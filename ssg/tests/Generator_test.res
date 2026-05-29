open BunTest
open FileSystem

let tmp = join(importMetaDir, "tmp-generator-tests")
let createFile = (path, content) => FileSystem.writeFileSync(join(tmp, path), content)

beforeAll(() => {
    mkdirSync(join(tmp, "src/blog/some-article"), {"recursive": true})
    createFile("src/blog/some-article/index.md", "[App]")
    createFile("src/blog/some-article/HelloWorld.van.js", `
    export const App = () => {
        const { p } = van.tags;
        return p("hello world")
    }
    `)
})

afterAll(() => rmSync(tmp, {"recursive": true, "force": true}))

testAsync("generator integration test", async () => {
    let root = join(tmp, "src")
    let path = join(tmp, "src/blog/some-article/index.md")
    let html = await Generator.generate(path, root, ~isServing=false)

    expect(html)->toContain("<p>hello world</p>")
    expect(html)->not_->toContain(`<script id="__hmr__">`)
})
