// Preprocessor_test.res
open BunTest

test("div with id", () => {
  let html = Preprocessor.process("[#hero]\n\tHello\n")
  expect(html)->toContain("<div id=\"hero\">")
  expect(html)->toContain("Hello")
})

test("div with class", () => {
  let html = Preprocessor.process("[.highlight]\n\tHello\n")
  expect(html)->toContain("<div class=\"highlight\">")
})

test("div with id and multiple classes", () => {
  let html = Preprocessor.process("[#about.selected.some]\n\tabout section\n")
  expect(html)->toContain("<div id=\"about\" class=\"selected some\">")
})

test("nested div", () => {
  let html = Preprocessor.process("[#outer]\n\t[#inner]\n\t\tHello\n")
  expect(html)->toContain("<div id=\"outer\">")
  expect(html)->toContain("<div id=\"inner\">")
  expect(html)->toContain("Hello")
})

test("inner div markdown is parsed", () => {
  let html = Preprocessor.process("[#hero]\n\t# My Title\n")
  expect(html)->toContain("<div id=\"hero\">")
  expect(html)->toContain("<h1>My Title</h1>")
})

test("outter div markdown is parsed", () => {
  let html = Preprocessor.process("# Title\n\n[#hero]\n\tHello\n")
  expect(html)->toContain("<h1>Title</h1>")
  expect(html)->toContain("<div id=\"hero\">")
})
