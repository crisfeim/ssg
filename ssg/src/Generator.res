@module("fs") external readFileSync: (string, string) => string = "readFileSync"
@module("path") external relative: (string, string) => string = "relative"

@module("./vanjs-bundle.js") external vanJsSource: string = "default"

@send external replaceRegExpBy: (string, RegExp.t, string) => string = "replace"
@new external makeRegex: (string, string) => RegExp.t = "RegExp"

let clientSrc = (componentPaths: array<string>): string => componentPaths
  ->Array.map(path => readFileSync(path, "utf8")->replaceRegExpBy(makeRegex("^export\\s+", "gm"), ""))
  ->Array.join("\n")

let clientScript = (
  dynamicComponents: array<string>,
  components: dict<Component.t>,
  componentPaths: array<string>,
): string => {
  if Array.length(dynamicComponents) === 0 { "" }
  else {
    let registryEntries =
      dynamicComponents
      ->Array.map(name => {
        let key = Dict.keysToArray(components)->Array.find(k =>
            String.toLowerCase(k) === String.toLowerCase(name->replaceRegExpBy(makeRegex("-", "g"), ""))
          )
        switch key {
        | None => ""
        | Some(k) => `registry["${name}"] = ${k}`
        }
      })
      ->Array.join("\n")

    `<script>
${vanJsSource}
${clientSrc(componentPaths)}
const registry = {}
${registryEntries}
document.querySelectorAll('[data-component]').forEach(el => {
  const name = el.dataset.component
  const props = Object.fromEntries(
    Object.entries(el.dataset).filter(([k]) => k !== 'component')
  )
  const comp = registry[name]
  if (comp) van.add(el, comp(props))
})
</script>`
  }
}

let generatePage = async (pagePath: string, srcRoot: string, isServing: bool): string => {
  let files = Walker.walk(pagePath, srcRoot)
  let {slots, components} = await Components.load(files.components)

  let raw = readFileSync(pagePath, "utf8")
  let {md, dynamicComponents} = Shortcodes.render(raw, components)
  let html = Markdown.parse(md)
  let slots = Components.renderSlots(slots)

  let rawClientScript = clientScript(dynamicComponents, components, files.components)

  let clientScript = isServing
    ? rawClientScript
    : rawClientScript->replaceRegExpBy(makeRegex(`<script id="__hmr__">[\s\S]*?<\/script>`, ""), "")

  let css = files.css->Array.map(p => relative(srcRoot, p))
  let js = files.js->Array.map(p => relative(srcRoot, p))

  Layout.render({content: html, slots, css, js, clientScript})
}
