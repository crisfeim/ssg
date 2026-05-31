
let generate = async (pagePath: string, srcRoot: string, ~isServing: bool): string => {
	let files = Walker.walk(pagePath, srcRoot)
  let {slots, components} = await ComponentLoader.load(files.components)

  let raw = Fs.readFileSync(pagePath, "utf8")
  let {md, dynamicComponents} = ShortcodeRenderer.render(raw, components)
  let html = Markdown.parse(md)
  let slots = Slot.make(slots)

  let clientScript = HydrationScript.make(dynamicComponents, components, files.components)

  let css = files.css->Array.map(p => Path.relative(srcRoot, p))
  let js = files.js->Array.map(p => Path.relative(srcRoot, p))

  Layout.render({content: html, slots, css, js, clientScript, isServing})
}
