// Preprocessor.res
// Processes the extended markdown format:
//   1. Parses indentation-based block selectors like [#id.class]
//   2. Renders inner content with marked (CommonMark + footnotes)
//   3. Wraps blocks in <div id="..." class="...">

// ─── Externals ───────────────────────────────────────────────────────────────

@module("marked") external markedLib: {..} = "marked"
@module("marked-footnote") external markedFootnote: unit => 'a = "default"

// Call marked.use(markedFootnote()) once at module load
let () = markedLib["use"](markedFootnote())

/** marked(text) → HTML string */
let markedRender = (text: string): string => markedLib["parse"](text)

@new external makeRegex: (string, string) => RegExp.t = "RegExp"
@send external regexTest: (RegExp.t, string) => bool = "test"
@send external exec: (RegExp.t, string) => Nullable.t<RegExp.Result.t> = "exec"

// ─── Types ───────────────────────────────────────────────────────────────────

module Selector = {
    type t = {
        id: option<string>,
        classes: array<string>,
    }
}

type rec node =
  | Block({selector: string, children: array<node>})
  | Text({lines: array<string>})

// ─── Selector parsing ────────────────────────────────────────────────────────

/**
 * Parses a CSS-like selector string such as "#id.class1.class2".
 * Returns the id (if any) and list of classes.
 */
 let parseSelector = (selector: string): Selector.t => {
    let id_regex    = makeRegex("#([a-z][a-z0-9-_]*)", "")
    let class_regex = makeRegex("\\.([a-z][a-z0-9-_]*)", "g")

    let id = switch exec(id_regex, selector)->Nullable.toOption {
    | None => None
    | Some(m) =>
      let captures = RegExp.Result.matches(m)
      captures[0]
    }

    let classes = []
    let continue = ref(true)
    while continue.contents {
      switch exec(class_regex, selector)->Nullable.toOption {
      | None => continue := false
      | Some(m) =>
        let captures = RegExp.Result.matches(m)
        switch captures[0] {
        | Some(v) => Array.push(classes, v)
        | None => ()
        }
      }
    }

    {id, classes}
 }

 let isBlockSelector = (line: string): bool => makeRegex("^\\s*\\[([#.][\\w.\\-#]*)\\]\\s*$", "")
    ->regexTest(line)

 let extractSelector = (line: string): string => line
    ->String.trim
    ->String.slice(~start=1, ~end=-1)

/** Indentation level: each tab or pair of spaces counts as 1 unit. */
let indentLevel = (line: string): int => {
    let indent = switch exec(makeRegex("^(\\s*)", ""), line)->Nullable.toOption {
        | None => ""
        | Some(m) =>
        switch RegExp.Result.matches(m)[0] {
        | Some(v) => v
        | None => ""
        }
    }
    let spaces = ref(0)
    String.split(indent, "")->Array.forEach(ch => spaces := spaces.contents + (ch === "\t" ? 2 : 1))
    spaces.contents / 2
}

let baseIndent = (lines: array<string>): int => {
  let nonEmpty = lines->Array.filter(l => String.trim(l) !== "")
  if Array.length(nonEmpty) === 0 {
    0
  } else {
    nonEmpty
    ->Array.map(indentLevel)
    ->Array.reduce(999999, (acc, v) => v < acc ? v : acc)
  }
}

/** Removes n indentation units (1 unit = 2 equivalent spaces) from each line. */
let dedentLines = (lines: array<string>, n: int): array<string> => {
  let charsToRemove = n * 2
  lines->Array.map(line => {
    if String.trim(line) === "" { "" }
    else {
      let removed = ref(0)
      let i = ref(0)
      let s = line
      while i.contents < String.length(s) && removed.contents < charsToRemove {
        let ch = String.getUnsafe(s, i.contents)
        if ch === "\t" {
          removed := removed.contents + 2
          i := i.contents + 1
        } else if ch === " " {
          removed := removed.contents + 1
          i := i.contents + 1
        } else {
          i := String.length(s) // break
        }
      }
      String.slice(s, ~start=i.contents, ~end=String.length(s))
    }
  })
}

// ─── Parser ──────────────────────────────────────────────────────────────────

/**
 * Line-by-line parser that returns a tree of Block / Text nodes.
 */
let rec parseBlocks = (lines: array<string>): array<node> => {
  let nodes = []
  let i = ref(0)
  let len = Array.length(lines)

  while i.contents < len {
    let line = Array.getUnsafe(lines, i.contents)

    if isBlockSelector(line) {
      let selector = extractSelector(line)
      let selectorIndent = indentLevel(line)
      i := i.contents + 1

      // Collect child lines until we hit a non-empty line at <= selector indent
      let blockLines = []
      let collecting = ref(true)
      while collecting.contents && i.contents < len {
        let next = Array.getUnsafe(lines, i.contents)
        if String.trim(next) !== "" && indentLevel(next) <= selectorIndent {
          collecting := false
        } else {
          let _ = Array.push(blockLines, next)
          i := i.contents + 1
        }
      }

      // Strip trailing blank lines
      let trimmed = ref(blockLines)
      let trimming = ref(true)
      while trimming.contents {
        let arr = trimmed.contents
        let last = Array.length(arr) - 1
        if last >= 0 && String.trim(Array.getUnsafe(arr, last)) === "" {
          trimmed := arr->Array.slice(~start=0, ~end=last)
        } else {
          trimming := false
        }
      }

      let base = baseIndent(trimmed.contents)
      let dedented = dedentLines(trimmed.contents, base)

      let _ = Array.push(nodes, Block({selector, children: parseBlocks(dedented)}))
    } else {
      // Collect consecutive non-selector lines
      let textLines = []
      while i.contents < len && !isBlockSelector(Array.getUnsafe(lines, i.contents)) {
        let _ = Array.push(textLines, Array.getUnsafe(lines, i.contents))
        i := i.contents + 1
      }
      if textLines->Array.some(l => String.trim(l) !== "") {
        let _ = Array.push(nodes, Text({lines: textLines}))
      }
    }
  }

  nodes
}


// ─── Renderer ────────────────────────────────────────────────────────────────
let rec renderNodes = (nodes: array<node>): string =>  nodes
  ->Array.map(node =>
    switch node {
    | Text({lines}) => markedRender(lines->Array.join("\n"))
    | Block({selector, children}) =>
      let {id, classes} = parseSelector(selector)
      let idAttr = switch id {
      | None => ""
      | Some(v) => ` id="${v}"`
      }
      let classAttr = Array.length(classes) > 0
          ? ` class="${classes->Array.join(" ")}"`
          : ""

      let inner = renderNodes(children)

      `<div${idAttr}${classAttr}>${inner}</div>`
    }
  )
  ->Array.join("")

  // ─── Public API ──────────────────────────────────────────────────────────────

  /** Processes the extended markdown text and returns an HTML string. */
  let process = (text: string): string => {
    let lines = String.split(text, "\n")
    let nodes = parseBlocks(lines)
    renderNodes(nodes)
  }
