// Parser.res

@module("mini-van-plate/van-plate") external miniVan: 'a = "default"
@val external globalThis: {..} = "globalThis"

type component
type processResult = {
  html: string,
  dynamicComponents: array<string>,
}

// ─── Regex helpers ───────────────────────────────────────────────────────────

@new external makeRegex: (string, string) => RegExp.t = "RegExp"
@send external exec: (RegExp.t, string) => Nullable.t<RegExp.Result.t> = "exec"
@send external replace: (string, RegExp.t, (string, string, string) => string) => string = "replace"

@send external render: ({..}) => string = "render"
let callComponent = (comp: component, props: dict<string>): string =>
  (comp->Obj.magic)(props)->render

// ─── Normalization ───────────────────────────────────────────────────────────

let normalizeMultiline = (text: string): string => {
  let re = makeRegex("\\[([A-Za-z][A-Za-z0-9-]*)\\n([\\s\\S]*?)\\]", "g")
  text->replace(re, (_match, name, body) => {
    let props =
      body
      ->String.split("\n")
      ->Array.map(String.trim)
      ->Array.filter(s => s !== "")
      ->Array.join(" ")
    `[${name} ${props}]`
  })
}

let stripCode = (text: string): string => {
  let fences = makeRegex("```[\\s\\S]*?```", "g")
  let inline = makeRegex("`[^`]*`", "g")
  text
  ->String.replaceRegExp(fences, "")
  ->String.replaceRegExp(inline, "")
}

// ─── Prop parsing ────────────────────────────────────────────────────────────

let parseQuotedProps = (propsStr: string): dict<string> => {
  let d = Dict.make()
  let re = makeRegex("([a-z][a-z0-9-]*)=\"([^\"]*)\"", "gi")
  let continue = ref(true)
  while continue.contents {
    switch exec(re, propsStr)->Nullable.toOption {
    | None => continue := false
    | Some(m) =>
      let captures = RegExp.Result.matches(m)
      switch (captures[0], captures[1]) {
      | (Some(k), Some(v)) => Dict.set(d, k, v)
      | _ => ()
      }
    }
  }
  d
}

let parseColonProps = (propsStr: string): dict<string> => {
  let d = Dict.make()
  let re = makeRegex("([a-z][a-z0-9-]*):([^]*?)(?=\\s+[a-z][a-z0-9-]*:|$)", "gi")
  let continue = ref(true)
  while continue.contents {
    switch exec(re, propsStr)->Nullable.toOption {
    | None => continue := false
    | Some(m) =>
      let captures = RegExp.Result.matches(m)
      switch (captures[0], captures[1]) {
      | (Some(k), Some(v)) => Dict.set(d, k, String.trim(v))
      | _ => ()
      }
    }
  }
  d
}

// ─── Shortcode parsing ───────────────────────────────────────────────────────

type shortcode = {
  raw: string,
  name: string,
  props: dict<string>,
}

let parse = (text: string): array<shortcode> => {
  let normalized = normalizeMultiline(text)
  let stripped = stripCode(normalized)
  let results = []
  let re = makeRegex("\\[([A-Za-z][A-Za-z0-9-]*)([^\\]]*)\\](?!\\()", "g")
  let continue = ref(true)
  while continue.contents {
    switch exec(re, stripped)->Nullable.toOption {
    | None => continue := false
    | Some(m) =>
      let raw = RegExp.Result.fullMatch(m)
      let captures = RegExp.Result.matches(m)
      switch (captures[0], captures[1]) {
      | (Some(name), Some(propsStr)) =>
        let trimmed = String.trim(propsStr)
        let quotedProps = parseQuotedProps(trimmed)
        let props =
          if Dict.keysToArray(quotedProps)->Array.length > 0 {
            quotedProps
          } else {
            parseColonProps(trimmed)
          }
        Array.push(results, {raw, name, props})
      | _ => ()
      }
    }
  }
  results
}

// ─── Component helpers ───────────────────────────────────────────────────────

let makeDataComponent = (name: string, props: dict<string>): string => {
  let dataAttrs =
    Dict.toArray(props)
    ->Array.map(((k, v)) => `data-${k}="${v}"`)
    ->Array.join(" ")
  `<div data-component="${name}" ${dataAttrs}></div>`
}

let getComponent = (name: string, components: dict<component>): option<component> => {
  let needle = name->String.replaceRegExp(makeRegex("-", "g"), "")->String.toLowerCase
  Dict.keysToArray(components)
  ->Array.find(k => String.toLowerCase(k) === needle)
  ->Option.map(k => Dict.getUnsafe(components, k))
}

// ─── Public API ──────────────────────────────────────────────────────────────

let process = (html: string, components: dict<component>): processResult => {
  globalThis["van"] = miniVan

  let shortcodes = parse(html)
  let dynamicComponents = []
  let currentHtml = ref(html)

  shortcodes->Array.forEach(({raw, name, props}) => {
    switch getComponent(name, components) {
    | None => Console.warn(`Component not found: ${name}`)
    | Some(comp) =>
      let isDynamic: bool = comp->Obj.magic->Dict.get("dynamic")->Option.getOr(false)
      if isDynamic {
        currentHtml := String.replace(currentHtml.contents, raw, makeDataComponent(name, props))
        if !(Array.includes(dynamicComponents, name)) {
          Array.push(dynamicComponents, name)
        }
      } else {
        let rendered: string = callComponent(comp, props)
        currentHtml := String.replace(currentHtml.contents, raw, rendered)
      }
    }
  })

  {html: currentHtml.contents, dynamicComponents}
}
