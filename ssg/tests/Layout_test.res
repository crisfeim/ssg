open BunTest

test("renders article's content", () => {
  let html = Layout.render({ content: "<p>Hello</p>", slots: {}, css: [], js: [], clientScript: "" , isServing: false  })
  expect(html)->toContain("<article>")
  expect(html)->toContain("<p>Hello</p>")
})

test("header is placed before main", () => {
  let header: SlotRenderer.rendered = { header: Header("<h1>My Blog</h1>") }
  let html = Layout.render({ content: "<p>Hello</p>", slots: header, css: [], js: [], clientScript: "", isServing: false })
  expect(html->String.indexOf("<header>"))->toBeLessThan(html->String.indexOf("<main>"))
  expect(html)->toContain("<header><h1>My Blog</h1></header>")
})

test("pagefoot is placed within the article after the content", () => {
  let pagefoot: SlotRenderer.rendered = { pagefoot: Pagefoot("<p>\xc2\xa9 2025</p>") }
  let html = Layout.render({ content: "<p>Hello</p>", slots: pagefoot, css: [], js: [], clientScript: "" , isServing: false  })
  expect(html->String.indexOf("<p>Hello</p>"))->toBeLessThan(html->String.indexOf("<footer>"))
  expect(html->String.indexOf("<footer>"))->toBeLessThan(html->String.indexOf("</article>"))
})

test("render omits slots if undefined", () => {
  let html = Layout.render({ content: "<p>Hello</p>", slots: {}, css: [], js: [], clientScript: "" , isServing: false  })
  expect(html)->not_->toContain("<header>")
  expect(html)->not_->toContain("<footer>")
})

test("render includes scope's styles and js", () => {
  let html = Layout.render({ content: "<p>Hello</p>", slots: {}, css: ["blog/style.css"], js: ["blog/greeting.js"], clientScript: "" , isServing: false})
  expect(html)->toContain("<link rel=\"stylesheet\" href=\"/blog/style.css\">")
  expect(html)->toContain("<script src=\"/blog/greeting.js\">")
})
