// Parser_test.res
open BunTest

// ── parse ───────────────────────────────────────────────────────

let first = (array) => array->Array.getUnsafe(0)

test("parses shortcode with no props", () => {
  let result = Parser.parse("<p>[counter]</p>")->first
  expect(result.name)->toBe("counter")
  expect(result.props)->toEqual(dict{})
})

test("parses shortcode with props", () => {
  let result = Parser.parse("[hello name=\"world\"]")->first
  expect(result.name)->toBe("hello")
  expect(result.props)->toEqual(dict{"name": "world"})
})

test("parses multiple shortcodes", () => {
  let result = Parser.parse("[hello name=\"world\"] [counter start=\"5\"]")
  expect(result)->toHaveLength(2)
})

test("escapes markdown links", () => {
  let result = Parser.parse("[Some](https://example.com)")
  expect(result)->toHaveLength(0)
})

test("escapes arrays within codeblocks", () => {
  let result = Parser.parse("```swift\nlet some = [Array]()\n```")
  expect(result)->toHaveLength(0)
})

test("escapes bracket text within inline shortcode", () => {
  let result = Parser.parse("texto `[counter]` texto")
  expect(result)->toHaveLength(0)
})

test("parses props with : syntax", () => {
  let result = Parser.parse("[Image src:@shared/media/heart.jpeg]")->first
  expect(result.props)->toEqual(dict{"src": "@shared/media/heart.jpeg"})
})

test("parses props with spaces when using : syntax", () => {
  let result = Parser.parse("[Image alt:Sagrado corazón de Jesús]")->first
  expect(result.props)->toEqual(dict{"alt": "Sagrado corazón de Jesús"})
})

test("parss multiple props with : syntax", () => {
  let result = Parser.parse("[Image src:@shared/media/heart.jpeg alt:Sagrado corazón]")->first
  expect(result.props)->toEqual(dict{"src": "@shared/media/heart.jpeg", "alt": "Sagrado corazón"})
})

test("parses multiline with : syntax", () => {
  let result = Parser.parse("[image\n    src:@shared/media/heart.jpeg\n    alt:Sagrado corazón\n]")->first
  expect(result.props)->toEqual(dict{"src": "@shared/media/heart.jpeg", "alt": "Sagrado corazón"})
})

test("escapes markdown links in indented sections", () => {
  let input = "[#work]\n    - [SmartWifi](https://apps.apple.com)\n    - [Vivo](https://apps.apple.com)"
  let result = Parser.parse(input)
  expect(result->Array.find(r => r.name === "SmartWifi"))->toBeUndefined
  expect(result->Array.find(r => r.name === "Vivo"))->toBeUndefined

  let input1 = "- [SmartWifi](https://apps.apple.com)\n[#next]\n    content"
  let result1 = Parser.parse(input1)
  expect(result1->Array.find(r => r.name === "SmartWifi"))->toBeUndefined
})

test("renders static component", () => {
  let components: dict<Parser.component> = %raw(`{
    Hello: Object.assign(({ name = "world" }) => {
      const { p } = van.tags
      return p("Hello " + name)
    }, { dynamic: false }),
    Counter: Object.assign(({ start = "0" }) => {
      const { span } = van.tags
      return span(start)
    }, { dynamic: true })
  }`)
  let {html} = Parser.process("<p>[hello name=\"world\"]</p>", components)
  expect(html)->toContain("<p>Hello world</p>")
})
