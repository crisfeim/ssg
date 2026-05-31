// Parser_test.res
open BunTest

// ── parse ───────────────────────────────────────────────────────

let first = (array) => array->Array.getUnsafe(0)

test("parses shortcode with no props", () => {
  let result = ShortcodeParser.parse("<p>[counter]</p>")->first
  expect(result.name)->toBe("counter")
  expect(result.props)->toEqual(dict{})
})

test("parses shortcode with props", () => {
  let result = ShortcodeParser.parse("[hello name=\"world\"]")->first
  expect(result.name)->toBe("hello")
  expect(result.props)->toEqual(dict{"name": "world"})
})

test("parses multiple shortcodes", () => {
  let result = ShortcodeParser.parse("[hello name=\"world\"] [counter start=\"5\"]")
  expect(result)->toHaveLength(2)
})

test("escapes markdown links", () => {
  let result = ShortcodeParser.parse("[Some](https://example.com)")
  expect(result)->toHaveLength(0)
})

test("escapes arrays within codeblocks", () => {
  let result = ShortcodeParser.parse("```swift\nlet some = [Array]()\n```")
  expect(result)->toHaveLength(0)
})

test("escapes bracket text within inline ShortcodeParser", () => {
  let result = ShortcodeParser.parse("texto `[counter]` texto")
  expect(result)->toHaveLength(0)
})

test("parses props with : syntax", () => {
  let result = ShortcodeParser.parse("[Image src:@shared/media/heart.jpeg]")->first
  expect(result.props)->toEqual(dict{"src": "@shared/media/heart.jpeg"})
})

test("parses props with spaces when using : syntax", () => {
  let result = ShortcodeParser.parse("[Image alt:Sagrado corazón de Jesús]")->first
  expect(result.props)->toEqual(dict{"alt": "Sagrado corazón de Jesús"})
})

test("parss multiple props with : syntax", () => {
  let result = ShortcodeParser.parse("[Image src:@shared/media/heart.jpeg alt:Sagrado corazón]")->first
  expect(result.props)->toEqual(dict{"src": "@shared/media/heart.jpeg", "alt": "Sagrado corazón"})
})

test("parses multiline with : syntax", () => {
  let result = ShortcodeParser.parse("[image\n    src:@shared/media/heart.jpeg\n    alt:Sagrado corazón\n]")->first
  expect(result.props)->toEqual(dict{"src": "@shared/media/heart.jpeg", "alt": "Sagrado corazón"})
})

test("escapes markdown links in indented sections", () => {
  let input = "[#work]\n    - [SmartWifi](https://apps.apple.com)\n    - [Vivo](https://apps.apple.com)"
  let result = ShortcodeParser.parse(input)
  expect(result->Array.find(r => r.name === "SmartWifi"))->toBeUndefined
  expect(result->Array.find(r => r.name === "Vivo"))->toBeUndefined

  let input1 = "- [SmartWifi](https://apps.apple.com)\n[#next]\n    content"
  let result1 = ShortcodeParser.parse(input1)
  expect(result1->Array.find(r => r.name === "SmartWifi"))->toBeUndefined
})
