open BunTest

test("renders static component", () => {
	let components: array<Component.t> = %raw(`[
	  {
	    name: "Hello",
	    implementation: Object.assign(({ name = "world" }) => {
	      const { p } = van.tags
	      return p("Hello " + name)
	    }, { dynamic: false })
	  }
	]`)
  let {md} = ShortcodeRenderer.render("<p>[hello name=\"world\"]</p>", components)
  expect(md)->toContain("<p>Hello world</p>")
})
