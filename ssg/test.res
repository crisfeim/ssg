// test.res


// src/Walker.res
// Traverses the directory tree from srcRoot up to the page's directory,
// collecting .css, .js, and .van.js files in scope order.

type result = {
	css: array<string>,
	js: array<string>,
	components: array<string>,
}

// ─── Node / Bun externals ────────────────────────────────────────────────────

@module("fs") external readdirSync: string => array<string> = "readdirSync"

type statResult
@module("fs") external statSync: string => statResult = "statSync"
@send external isFile: statResult => bool = "isFile"

@module("path") external join2: (string, string) => string = "join"
@module("path") external join3: (string, string, string) => string = "join"
@module("path") external dirname: string => string = "dirname"
@module("path") external relative: (string, string) => string = "relative"

// ─── Helpers ─────────────────────────────────────────────────────────────────

let isComponent = (filePath: string) => String.endsWith(filePath, ".van.js")
let isJs = (filePath: string) => String.endsWith(filePath, ".js") && !isComponent(filePath)
let isCss = (filePath: string) => String.endsWith(filePath, ".css")

/**
 * Returns all ancestor directories from srcRoot down to pageDir (inclusive).
 *
 * Example for srcRoot="/proj/src" and pagePath="/proj/src/blog/post/index.md":
 *	 ["/proj/src", "/proj/src/blog", "/proj/src/blog/post"]
 */
let directoryList = (srcRoot: string, pagePath: string): array<string> => {
	let pageDir = dirname(pagePath)
	let rel = relative(srcRoot, pageDir)
	let parts = rel === "" ? [] : String.split(rel, "/")

	let dirs = [srcRoot]
	let _ = parts->Array.reduceWithIndex(srcRoot, (acc, part, _i) => {
		let next = join2(acc, part)
		let _ = Array.push(dirs, next)
		next
	})
	dirs
}

/**
 * Given the absolute path of a page and the source root, returns all files
 * (css, js, components) in scope, ordered from most general to most specific.
 */
let walk = (pagePath: string, srcRoot: string): result => {
	let dirs = directoryList(srcRoot, pagePath)

	let css = []
	let js = []
	let components = []

	dirs->Array.forEach(dir => {
		let files = try {
			readdirSync(dir)
			->Array.map(f => join2(dir, f))
			->Belt.SortArray.stableSortBy((a, b) => compare(a, b))
		} catch { | _ => [] }

		files->Array.forEach(filePath => {
			let stat = try Some(statSync(filePath)) catch { | _ => None }
			switch stat {
			| None => ()
			| Some(s) =>
				if isFile(s) {
					if isComponent(filePath) {
						let _ = Array.push(components, filePath)
					} else if isJs(filePath) {
						let _ = Array.push(js, filePath)
					} else if isCss(filePath) {
						let _ = Array.push(css, filePath)
					}
				}
			}
		})
	})

	{css, js, components}
}


// src/Server.res
let src = Bun.import_meta_dir

type request =
	| Asset
	| Index
	| Reload

let parse = req => {
	let url = Bun.makeURL(req->Bun.url)
	let pathname = url->Bun.pathname
	let isAsset = pathname->Regex.match(Regex.makeRegex(`\.(css|js|png|jpg|jpeg|gif|webp|svg|ico|avif)$`, ""))->Nullable.toOption->Option.isSome
	if isAsset { Asset }
	else { Index }
}

Bun.serve({
	port: 3000,
	idleTimeout: 255,
	fetch: async req => {
		let url = Bun.makeURL(req->Bun.url)
		let pathname = url->Bun.pathname

		switch req->parse {
		| Asset =>
			let file = Bun.file(src ++ pathname)
			if (await file->Bun.exists) {
				Bun.makeResponse("", {"status": 200})
			} else {
				Bun.makeResponse("Not found", {"status": 404})
			}
		| Index  => Bun.makeResponse("hello", {"status": 200})
		| Reload => Bun.makeResponse("@todo", {"status": 404})
		}
  }
})


// src/Shortcodes.res
@module("mini-van-plate/van-plate") external miniVan: 'a = "default"
@val external globalThis: {..} = "globalThis"

type result = {
	md: string,
	dynamicComponents: array<string>,
}

// ─── Regex helpers ───────────────────────────────────────────────────────────

@new external makeRegex: (string, string) => RegExp.t = "RegExp"
@send external exec: (RegExp.t, string) => Nullable.t<RegExp.Result.t> = "exec"
@send external replace: (string, RegExp.t, (string, string, string) => string) => string = "replace"

@send external render: ({..}) => string = "render"
let callComponent = (comp: Component.t, props: dict<string>): string =>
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

let getComponent = (name: string, components: dict<Component.t>): option<Component.t> => {
	let needle = name->String.replaceRegExp(makeRegex("-", "g"), "")->String.toLowerCase
	Dict.keysToArray(components)
	->Array.find(k => String.toLowerCase(k) === needle)
	->Option.map(k => Dict.getUnsafe(components, k))
}

// ─── Public API ──────────────────────────────────────────────────────────────

let render = (md: string, components: dict<Component.t>): result => {
	globalThis["van"] = miniVan

	let shortcodes = parse(md)
	let dynamicComponents = []
	let currentMd = ref(md)

	shortcodes->Array.forEach(({raw, name, props}) => {
		switch getComponent(name, components) {
		| None => Console.warn(`Component not found: ${name}`)
		| Some(comp) =>
			let isDynamic: bool = comp->Obj.magic->Dict.get("dynamic")->Option.getOr(false)
			if isDynamic {
				currentMd := String.replace(currentMd.contents, raw, makeDataComponent(name, props))
				if !(Array.includes(dynamicComponents, name)) {
					Array.push(dynamicComponents, name)
				}
			} else {
				let rendered: string = callComponent(comp, props)
				currentMd := String.replace(currentMd.contents, raw, rendered)
			}
		}
	})

	{md: currentMd.contents, dynamicComponents}
}


// src/Markdown.res
// Processes the extended markdown format:
//	 1. Parses indentation-based block selectors like [#id.class]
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

type selector = {
	id: option<string>,
	classes: array<string>,
}

type rec node =
	| Block({selector: string, children: array<node>})
	| Text({lines: array<string>})

// ─── Dom selector parsing ────────────────────────────────────────────────────────

/**
 * Parses a CSS-like selector string such as "#id.class1.class2".
 * Returns the id (if any) and list of classes.
 */
 let parseSelector = (selector: string): selector => {
	let id_regex	= makeRegex("#([a-z][a-z0-9-_]*)", "")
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
	open Array
	let nonEmpty = lines->filter(l => String.trim(l) !== "")
	if nonEmpty->length === 0 {
		0
	} else {
		nonEmpty->map(indentLevel)->reduce(999999, (acc, v) => v < acc ? v : acc)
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
let rec renderNodes = (nodes: array<node>): string =>	nodes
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
let parse = (text: string): string => {
	let lines = String.split(text, "\n")
	let nodes = parseBlocks(lines)
	renderNodes(nodes)
}


// src/Generator.res
@module("fs") external readFileSync: (string, string) => string = "readFileSync"
@module("path") external relative: (string, string) => string = "relative"

let vanJsSource = `const van = (() => {let e,t,r,o,l,s,n=Object.getPrototypeOf,i={isConnected:1},f={},h=n(i),u=n(n),a=(e,t,r,o)=>(e??(o?setTimeout(r,o):queueMicrotask(r),new Set)).add(t),d=(e,t,o)=>{let l=r;r=t;try{return e(o)}catch(e){return console.error(e),o}finally{r=l}},w=e=>e.filter(e=>e.t?.isConnected),c=e=>l=a(l,e,()=>{for(let e of l)e.o=w(e.o),e.l=w(e.l);l=s},1e3),_={get val(){return r?.i?.add(this),this.rawVal},get oldVal(){return r?.i?.add(this),this.h},set val(o){r?.u?.add(this),o!==this.rawVal&&(this.rawVal=o,this.o.length+this.l.length?(t?.add(this),e=a(e,this,v)):this.h=o)}},S=e=>({__proto__:_,rawVal:e,h:e,o:[],l:[]}),g=(e,t)=>{let r={i:new Set,u:new Set},l={f:e},s=o;o=[];let n=d(e,r,t);n=(n??document).nodeType?n:new Text(n);for(let e of r.i)r.u.has(e)||(c(e),e.o.push(l));for(let e of o)e.t=n;return o=s,l.t=n},y=(e,t=S(),r)=>{let l={i:new Set,u:new Set},s={f:e,s:t};s.t=r??o?.push(s)??i,t.val=d(e,l,t.rawVal);for(let e of l.i)l.u.has(e)||(c(e),e.l.push(s));return t},b=(e,...t)=>{for(let r of t.flat(1/0)){let t=n(r??0),o=t===_?g(()=>r.val):t===u?g(r):r;o!=s&&e.append(o)}return e},m=(e,t,...r)=>{let[{is:o,...l},...i]=n(r[0]??0)===h?r:[{},...r],a=e?document.createElementNS(e,t,{is:o}):document.createElement(t,{is:o});for(let[e,r]of Object.entries(l)){let o=t=>t?Object.getOwnPropertyDescriptor(t,e)??o(n(t)):s,l=t+","+e,i=f[l]??=o(n(a))?.set??0,h=e.startsWith("on")?(t,r)=>{let o=e.slice(2);a.removeEventListener(o,r),a.addEventListener(o,t)}:i?i.bind(a):a.setAttribute.bind(a,e),d=n(r??0);e.startsWith("on")||d===u&&(r=y(r),d=_),d===_?g(()=>(h(r.val,r.h),a)):h(r)}return b(a,i)},x=e=>({get:(t,r)=>m.bind(s,e,r)}),j=(e,t)=>t?t!==e&&e.replaceWith(t):e.remove(),v=()=>{let r=0,o=[...e].filter(e=>e.rawVal!==e.h);do{t=new Set;for(let e of new Set(o.flatMap(e=>e.l=w(e.l))))y(e.f,e.s,e.t),e.t=s}while(++r<100&&(o=[...t]).length);let l=[...e].filter(e=>e.rawVal!==e.h);e=s;for(let e of new Set(l.flatMap(e=>e.o=w(e.o))))j(e.t,g(e.f,e.t)),e.t=s;for(let e of l)e.h=e.rawVal};const van={tags:new Proxy(e=>new Proxy(m,x(e)),x()),hydrate:(e,t)=>j(e,g(t,e)),add:b,state:S,derive:y};return {tags:new Proxy(e=>new Proxy(m,x(e)),x()),hydrate:(e,t)=>j(e,g(t,e)),add:b,state:S,derive:y}
})()
`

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
	open Array

  if length(dynamicComponents) === 0 { "" } else {
 		let registryEntries = dynamicComponents
      ->map(name => {
        let key = Dict.keysToArray(components)->find(k =>
            String.toLowerCase(k) === String.toLowerCase(name->replaceRegExpBy(makeRegex("-", "g"), ""))
          )
        switch key {
        | None => ""
        | Some(k) => `registry["${name}"] = ${k}`
        }
      })
      ->join("\n")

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

let generate = async (pagePath: string, srcRoot: string, ~isServing: bool): string => {
	let files = Walker.walk(pagePath, srcRoot)
  let {slots, components} = await Components.load(files.components)

  let raw = readFileSync(pagePath, "utf8")
  let {md, dynamicComponents} = Shortcodes.render(raw, components)
  let html = Markdown.parse(md)
  let slots = Components.renderSlots(slots)

  let clientScript = clientScript(dynamicComponents, components, files.components)

  let css = files.css->Array.map(p => relative(srcRoot, p))
  let js = files.js->Array.map(p => relative(srcRoot, p))

  Layout.render({content: html, slots, css, js, clientScript, isServing})
}


// src/Layout.res
// Renders the full HTML page shell, injecting CSS links, JS scripts,
// client-side component hydration, and the HMR dev-server script.

type options = {
	content: string,
	slots: Dict.t<string>,
	css: array<string>,
	js: array<string>,
	clientScript: string,
	isServing: bool
}

let make = (slots: Dict.t<string>, ~tag: string, ~slot: string): string =>
	switch Dict.get(slots, slot) {
	| None => ""
	| Some(inner) => `<${tag}>${inner}</${tag}>`
	}

let hmr: string = `
(() => {
	if (window.__hmr_active__) return
	window.__hmr_active__ = true

	function morph(current, incoming) {
		const inAttrs = incoming.attributes ?? []
		const curAttrs = current.attributes ?? []
		for (const { name, value } of inAttrs) {
			if (current.getAttribute?.(name) !== value) current.setAttribute?.(name, value)
		}
		for (const { name } of [...(curAttrs ?? [])]) {
			if (!incoming.hasAttribute?.(name)) current.removeAttribute?.(name)
		}
		if (incoming.nodeType === Node.TEXT_NODE) {
			if (current.textContent !== incoming.textContent) current.textContent = incoming.textContent
			return
		}
		const curChildren = [...current.childNodes]
		const incChildren = [...incoming.childNodes]
		let ci = 0
		for (let ii = 0; ii < incChildren.length; ii++) {
			const inc = incChildren[ii]
			const cur = curChildren[ci]
			if (!cur) { current.appendChild(inc.cloneNode(true)); ci++; continue }
			if (cur.nodeType !== inc.nodeType || cur.nodeName !== inc.nodeName) {
				current.replaceChild(inc.cloneNode(true), cur); ci++; continue
			}
			morph(cur, inc)
			ci++
		}
		while (ci < curChildren.length) { current.removeChild(curChildren[ci]); ci++ }
	}

	function mountDynamicComponents() {
		document.querySelectorAll('[data-component]').forEach(el => {
			if (el.children.length > 0) return
			const name = el.dataset.component
			const props = Object.fromEntries(
				Object.entries(el.dataset).filter(([k]) => k !== 'component')
			)
			const comp = window.__registry__?.[name]
			if (comp) van.add(el, comp(props))
		})
	}

	async function execScripts(scripts) {
		for (const inc of scripts) {
			await new Promise((resolve) => {
				const s = document.createElement('script')
				if (inc.src) {
					s.src = inc.src.split('?')[0] + '?' + Date.now()
					s.onload = resolve; s.onerror = resolve
				} else {
					s.textContent = '(()=>{ ' + inc.textContent + ' })()'
					resolve()
				}
				document.body.appendChild(s)
			})
		}
	}

	async function applyUpdate(url) {
		const targetUrl = url || location.pathname
		const normalized = targetUrl.endsWith('/') ? targetUrl : targetUrl + '/'
		let doc
		try {
			const res = await fetch(normalized)
			const html = await res.text()
			doc = new DOMParser().parseFromString(html, 'text/html')
			doc.querySelectorAll('img[src], source[src], img[srcset]').forEach(el => {
				const attr = el.hasAttribute('srcset') ? 'srcset' : 'src'
				const val = el.getAttribute(attr)
				if (val && !val.startsWith('/') && !val.startsWith('http')) {
					el.setAttribute(attr, new URL(val, location.origin + normalized).pathname)
				}
			})
		} catch(err) { alert('fetch error: ' + err.message); return }

		const currentLinks = new Map(
			[...document.querySelectorAll('link[rel=stylesheet]')]
				.map(l => [l.getAttribute('href').split('?')[0], l])
		)
		const incomingHrefs = new Set(
			[...doc.querySelectorAll('link[rel=stylesheet]')]
				.map(l => l.getAttribute('href').split('?')[0])
		)
		currentLinks.forEach((el, href) => { if (!incomingHrefs.has(href)) el.remove() })
		const cssLoads = []
		doc.querySelectorAll('link[rel=stylesheet]').forEach(inc => {
			const href = inc.getAttribute('href').split('?')[0]
			if (!currentLinks.has(href)) {
				const link = document.createElement('link')
				link.rel = 'stylesheet'
				link.href = href + '?' + Date.now()
				cssLoads.push(new Promise(r => { link.onload = r; link.onerror = r }))
				document.head.appendChild(link)
			}
		})
		await Promise.all(cssLoads)

		const curArticle = document.querySelector('article')
		const incArticle = doc.querySelector('article')
		if (curArticle && incArticle) morph(curArticle, incArticle)
		for (const sel of ['header', 'footer']) {
			const cur = document.querySelector(sel)
			const inc = doc.querySelector(sel)
			if (cur && inc) morph(cur, inc)
		}

		document.querySelectorAll('body > script:not([id="__hmr__"])').forEach(s => s.remove())
		await execScripts([...doc.querySelectorAll('body > script:not([id="__hmr__"])')])
		mountDynamicComponents()

		if (url && url !== location.pathname) {
			window.scrollTo(0, 0)
			history.pushState({}, '', normalized)
		}
	}

	const sse = new EventSource('/reload')
	sse.onmessage = async (e) => {
		const url = e.data.trim()
		if (url === 'css') {
			document.querySelectorAll('link[rel=stylesheet]').forEach(link => {
				link.href = link.href.split('?')[0] + '?' + Date.now()
			})
		} else {
			await applyUpdate(url)
		}
	}
	sse.onerror = () => {
		if (sse.readyState === EventSource.CLOSED) window.__hmr_active__ = false
	}
})()
`
let hmrScript = `<script id="__hmr__">${hmr}</script>`

let render = ({content, slots, css, js, clientScript, isServing}: options): string => {
	let styles = css
		->Array.map(path => `<link rel="stylesheet" href="/${path}">`)
		->Array.join("\n")

	let scripts = js
		->Array.map(path => `<script src="/${path}"></script>`)
		->Array.join("\n")

	let header	 = slots->make(~tag="header", ~slot="Header")
	let pagehead = slots->make(~tag="div"	 , ~slot="Pagehead")
	let pagefoot = slots->make(~tag="footer", ~slot="Pagefoot")
	let footer	 = slots->make(~tag="footer", ~slot="Footer")

	let hmrScript = isServing ? hmrScript : ""

	`<!DOCTYPE html>
<html lang="en">
<head>
	<meta charset="UTF-8">
	<meta name="viewport" content="width=device-width, initial-scale=1" />
	${styles}
</head>
<body>
	${header}
	<main>
		<article>
			${pagehead}
			${content}
			${pagefoot}
		</article>
	</main>
	${footer}
	${scripts}
	${clientScript}
	${hmrScript}
</body>
</html>`
}


// src/Components.res
// Loads .van.js component files and classifies them as either
// layout slots (Header, Footer, Pagehead, Pagefoot) or page components.

@module("mini-van-plate/van-plate") external miniVan: 'a = "default"
@val external globalThis: {..} = "globalThis"

type result = {
  slots: dict<Component.t>,
  components: dict<Component.t>,
}

let isSlot = (name: string): bool => ["Header", "Footer", "Pagehead", "Pagefoot"]->Array.includes(name)

/**
 * Imports all .van.js files in `componentPaths`, then splits the exported
 * functions into slots (layout positions) and components (shortcode targets).
 *
 * A cache-bustinag query string is appended so changes are picked up in dev.
 */

@val external import: string => promise<dict<'a>> = "import"

let load = async (paths: array<string>): result => {
	open Array
  globalThis["van"] = miniVan

  let slots = dict{}
  let components = dict{}

  for i in 0 to paths->length - 1 {
  	let path = paths->getUnsafe(i)
   	let url = `${path}?t=${Date.now()->Float.toString}`

  	let exports = (await import(url))->Dict.toArray

	  exports->forEach(((name, value)) => {
			if typeof(value) === #function {
				let implementation: Component.t = value
			    if isSlot(name) {
						slots->Dict.set(name, implementation)
					} else {
	     			components->Dict.set(name, implementation)
			    }
			}
		})
 }

 {slots, components}
}

/**
 * Renders each slot component to an HTML string by calling
 * `component().render()` (mini-van-plate server API).
 */
let renderSlots = (slots: dict<Component.t>): dict<string> => {
  let rendered = dict{}
  slots->Dict.toArray->Array.forEach(((name, comp)) => {
    let html = comp(dict{})->Component.render
    rendered->Dict.set(name, html)
  })
  rendered
}


// src/Component.res
// opaque — these are JS functions
type vanNode
@send external render: vanNode => string = "render"
type props = dict<string>
type t = props => vanNode


// src/Lib/Regex.res
@send external replaceRegExpBy: (string, RegExp.t, string) => string = "replace"
@new external makeRegex: (string, string) => RegExp.t = "RegExp"
@send external match: (string, RegExp.t) => Nullable.t<array<string>> = "match"


// src/Lib/Bun.res
type request
type response

type config = {
  port: int,
  idleTimeout: int,
  fetch: request => promise<response>,
}

@module("bun") @val external serve: config => unit = "serve"

type url

@new external makeURL: string => url = "URL"
@get external pathname: url => string = "pathname"
@get external url: request => string = "url"

@new external makeResponse: (string, {..}) => response = "Response"

type bunFile
@module("bun") @val external file: string => bunFile = "file"
@send external exists: bunFile => promise<bool> = "exists"
@new external makeFileResponse: bunFile => response = "Response"
@val external import_meta_dir: string = "import.meta.dir"

external toResponse: bunFile => response = "%identity"


// tests/Components_test.res
open BunTest

@module("fs") external mkdirSync: (string, {..}) => unit = "mkdirSync"
@module("fs") external writeFileSync: (string, string) => unit = "writeFileSync"
@module("fs") external rmSync: (string, {..}) => unit = "rmSync"
@module("path") external join: (string, string) => string = "join"
@val external importMetaDir: string = "import.meta.dir"

let tmp = join(importMetaDir, "tmp-components-test")

beforeAll(() => {
  mkdirSync(tmp, {"recursive": true})
  writeFileSync(join(tmp, "Lib.van.js"), `
	import miniVan from "mini-van-plate/van-plate"
	const { p, h1 } = miniVan.tags
	export const Header = () => h1("My Blog")
	export const Hello = ({ name = "world" }) => p("Hello " + name)
	Hello.dynamic = false
  `)
  writeFileSync(join(tmp, "Counter.van.js"), `
	export const Counter = ({ start = "0" }) => {
	  const count = van.state(Number(start))
	  const { span, button } = van.tags
	  return span(count, button({ onclick: () => count.val++ }, "+"))
	}
	Counter.dynamic = true
  `)
})

afterAll(() => rmSync(tmp, {"recursive": true, "force": true}))

testAsync("detectects reserved slots correctly", async () => {
  let {slots, components} = await Components.load([join(tmp, "Lib.van.js")])
  expect(Dict.keysToArray(slots))->toContain("Header")
  expect(Dict.keysToArray(components))->toContain("Hello")
  expect(Dict.keysToArray(components))->not_->toContain("Header")
})

testAsync("dynamic components are parsed as components and not slots", async () => {
	let {slots, components} = await Components.load([join(tmp, "Counter.van.js")])
	expect(Dict.keysToArray(components))->toContain("Counter")
	expect(Dict.keysToArray(slots))->not_->toContain("Counter")
})

testAsync("renderSlots returns correct HTML string", async () => {
	let {slots, _} = await Components.load([join(tmp, "Lib.van.js")])
	let rendered = Components.renderSlots(slots)
	expect(Dict.getUnsafe(rendered, "Header"))->toBe("<h1>My Blog</h1>")
})


// tests/Shortcodes_test.res
// Parser_test.res
open BunTest

// ── parse ───────────────────────────────────────────────────────

let first = (array) => array->Array.getUnsafe(0)

test("parses shortcode with no props", () => {
  let result = Shortcodes.parse("<p>[counter]</p>")->first
  expect(result.name)->toBe("counter")
  expect(result.props)->toEqual(dict{})
})

test("parses shortcode with props", () => {
  let result = Shortcodes.parse("[hello name=\"world\"]")->first
  expect(result.name)->toBe("hello")
  expect(result.props)->toEqual(dict{"name": "world"})
})

test("parses multiple shortcodes", () => {
  let result = Shortcodes.parse("[hello name=\"world\"] [counter start=\"5\"]")
  expect(result)->toHaveLength(2)
})

test("escapes markdown links", () => {
  let result = Shortcodes.parse("[Some](https://example.com)")
  expect(result)->toHaveLength(0)
})

test("escapes arrays within codeblocks", () => {
  let result = Shortcodes.parse("```swift\nlet some = [Array]()\n```")
  expect(result)->toHaveLength(0)
})

test("escapes bracket text within inline shortcode", () => {
  let result = Shortcodes.parse("texto `[counter]` texto")
  expect(result)->toHaveLength(0)
})

test("parses props with : syntax", () => {
  let result = Shortcodes.parse("[Image src:@shared/media/heart.jpeg]")->first
  expect(result.props)->toEqual(dict{"src": "@shared/media/heart.jpeg"})
})

test("parses props with spaces when using : syntax", () => {
  let result = Shortcodes.parse("[Image alt:Sagrado corazón de Jesús]")->first
  expect(result.props)->toEqual(dict{"alt": "Sagrado corazón de Jesús"})
})

test("parss multiple props with : syntax", () => {
  let result = Shortcodes.parse("[Image src:@shared/media/heart.jpeg alt:Sagrado corazón]")->first
  expect(result.props)->toEqual(dict{"src": "@shared/media/heart.jpeg", "alt": "Sagrado corazón"})
})

test("parses multiline with : syntax", () => {
  let result = Shortcodes.parse("[image\n    src:@shared/media/heart.jpeg\n    alt:Sagrado corazón\n]")->first
  expect(result.props)->toEqual(dict{"src": "@shared/media/heart.jpeg", "alt": "Sagrado corazón"})
})

test("escapes markdown links in indented sections", () => {
  let input = "[#work]\n    - [SmartWifi](https://apps.apple.com)\n    - [Vivo](https://apps.apple.com)"
  let result = Shortcodes.parse(input)
  expect(result->Array.find(r => r.name === "SmartWifi"))->toBeUndefined
  expect(result->Array.find(r => r.name === "Vivo"))->toBeUndefined

  let input1 = "- [SmartWifi](https://apps.apple.com)\n[#next]\n    content"
  let result1 = Shortcodes.parse(input1)
  expect(result1->Array.find(r => r.name === "SmartWifi"))->toBeUndefined
})

test("renders static component", () => {
  let components: dict<Component.t> = %raw(`{
    Hello: Object.assign(({ name = "world" }) => {
      const { p } = van.tags
      return p("Hello " + name)
    }, { dynamic: false }),
    Counter: Object.assign(({ start = "0" }) => {
      const { span } = van.tags
      return span(start)
    }, { dynamic: true })
  }`)
  let {md} = Shortcodes.render("<p>[hello name=\"world\"]</p>", components)
  expect(md)->toContain("<p>Hello world</p>")
})


// tests/Layout_test.res
open BunTest

test("renders article's content", () => {
  let html = Layout.render({ content: "<p>Hello</p>", slots: dict{}, css: [], js: [], clientScript: "" , isServing: false  })
  expect(html)->toContain("<article>")
  expect(html)->toContain("<p>Hello</p>")
})

test("header is placed before main", () => {
  let header = dict{"Header": "<h1>My Blog</h1>"}
  let html = Layout.render({ content: "<p>Hello</p>", slots: header, css: [], js: [], clientScript: "", isServing: false })
  expect(html->String.indexOf("<header>"))->toBeLessThan(html->String.indexOf("<main>"))
  expect(html)->toContain("<header><h1>My Blog</h1></header>")
})

test("pagefoot is placed within the article after the content", () => {
  let pagefoot = dict{"Pagefoot": "<p>\xc2\xa9 2025</p>"}
  let html = Layout.render({ content: "<p>Hello</p>", slots: pagefoot, css: [], js: [], clientScript: "" , isServing: false  })
  expect(html->String.indexOf("<p>Hello</p>"))->toBeLessThan(html->String.indexOf("<footer>"))
  expect(html->String.indexOf("<footer>"))->toBeLessThan(html->String.indexOf("</article>"))
})

test("render omits slots if undefined", () => {
  let html = Layout.render({ content: "<p>Hello</p>", slots: dict{}, css: [], js: [], clientScript: "" , isServing: false  })
  expect(html)->not_->toContain("<header>")
  expect(html)->not_->toContain("<footer>")
})

test("render includes scope's styles and js", () => {
  let html = Layout.render({ content: "<p>Hello</p>", slots: dict{}, css: ["blog/style.css"], js: ["blog/greeting.js"], clientScript: "" , isServing: false})
  expect(html)->toContain("<link rel=\"stylesheet\" href=\"/blog/style.css\">")
  expect(html)->toContain("<script src=\"/blog/greeting.js\">")
})


// tests/Walker_test.res
// Walker_test.res
open BunTest
open FileSystem

let tmp = join(importMetaDir, "tmp-test")
let createEmptyFileAtTmp = path => writeFileSync(join(tmp, path), "")

beforeAll(() => {
  mkdirSync(join(tmp, "src/blog/some-article"), {"recursive": true})

  createEmptyFileAtTmp("src/global.css")
  createEmptyFileAtTmp("src/global.js")
  createEmptyFileAtTmp("src/Layout.van.js")

  createEmptyFileAtTmp("src/blog/style.css")
  createEmptyFileAtTmp("src/blog/greeting.js")
  createEmptyFileAtTmp("src/blog/Lib.van.js")
  createEmptyFileAtTmp("src/blog/index.md")

  createEmptyFileAtTmp("src/blog/some-article/style.css")
  createEmptyFileAtTmp("src/blog/some-article/Counter.van.js")
  createEmptyFileAtTmp("src/blog/some-article/index.md")
})

afterAll(() => rmSync(tmp, {"recursive": true, "force": true}))

test("walker retrieves all scoped files for a nested article", () => {
  let src = join(tmp, "src")
  let path_article = join(tmp, "src/blog/some-article/index.md")
  let result = Walker.walk(path_article, src)

  expect(result.css)->toEqual([
    join(tmp, "src/global.css"),
    join(tmp, "src/blog/style.css"),
    join(tmp, "src/blog/some-article/style.css"),
  ])

  expect(result.js)->toEqual([join(tmp, "src/global.js"), join(tmp, "src/blog/greeting.js")])

  expect(result.components)->toEqual([
    join(tmp, "src/Layout.van.js"),
    join(tmp, "src/blog/Lib.van.js"),
    join(tmp, "src/blog/some-article/Counter.van.js"),
  ])
})

test("walker retrieves only high level scope files for a non-nested page", () => {
  let src = join(tmp, "src")
  let pagePath = join(tmp, "src/blog/index.md")
  let result = Walker.walk(pagePath, src)

  expect(result.css)->toEqual([join(tmp, "src/global.css"), join(tmp, "src/blog/style.css")])

  expect(result.js)->toEqual([join(tmp, "src/global.js"), join(tmp, "src/blog/greeting.js")])

  expect(result.components)->toEqual([
    join(tmp, "src/Layout.van.js"),
    join(tmp, "src/blog/Lib.van.js"),
  ])
})


// tests/Generator_test.res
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


// tests/RequestParser_test.res
open BunTest

type request =
	| Asset
	| Index

module RequestParser = {
	let parse = pathname => {
		let isAsset = pathname->Regex.match(Regex.makeRegex(`\.(css|js|png|jpg|jpeg|gif|webp|svg|ico|avif)$`, ""))->Nullable.toOption->Option.isSome
		if isAsset { Asset }
		else { Index }
	}
}

test("request parser correctly parses assets", () => {
	expect(RequestParser.parse("some.png"))->toBe(Asset)
})

test("request parser correctyl parsers index", () => {
	expect(RequestParser.parse("src/some/"))->toBe(Index)
})


// tests/Markdown_test.res
// Preprocessor_test.res
open BunTest

test("div with id", () => {
  let html = Markdown.parse("[#hero]\n\tHello\n")
  expect(html)->toContain("<div id=\"hero\">")
  expect(html)->toContain("Hello")
})

test("div with class", () => {
  let html = Markdown.parse("[.highlight]\n\tHello\n")
  expect(html)->toContain("<div class=\"highlight\">")
})

test("div with id and multiple classes", () => {
  let html = Markdown.parse("[#about.selected.some]\n\tabout section\n")
  expect(html)->toContain("<div id=\"about\" class=\"selected some\">")
})

test("nested div", () => {
  let html = Markdown.parse("[#outer]\n\t[#inner]\n\t\tHello\n")
  expect(html)->toContain("<div id=\"outer\">")
  expect(html)->toContain("<div id=\"inner\">")
  expect(html)->toContain("Hello")
})

test("inner div markdown is parsed", () => {
  let html = Markdown.parse("[#hero]\n\t# My Title\n")
  expect(html)->toContain("<div id=\"hero\">")
  expect(html)->toContain("<h1>My Title</h1>")
})

test("outter div markdown is parsed", () => {
  let html = Markdown.parse("# Title\n\n[#hero]\n\tHello\n")
  expect(html)->toContain("<h1>Title</h1>")
  expect(html)->toContain("<div id=\"hero\">")
})


// tests/Lib/FileSystem.res
@module("fs") external mkdirSync: (string, {..}) => unit = "mkdirSync"
@module("fs") external writeFileSync: (string, string) => unit = "writeFileSync"
@module("fs") external rmSync: (string, {..}) => unit = "rmSync"
@module("path") external join: (string, string) => string = "join"
@val external importMetaDir: string = "import.meta.dir"


// tests/Lib/BunTest.res
// BunTest.res
@module("bun:test") external test: (string, unit => unit) => unit = "test"
@module("bun:test") external testAsync: (string, unit => promise<unit>) => unit = "test"
@module("bun:test") external beforeAll: (unit => unit) => unit = "beforeAll"
@module("bun:test") external afterAll: (unit => unit) => unit = "afterAll"

type expectation<'a>
@module("bun:test") external expect: 'a => expectation<'a> = "expect"
@send external toBe: (expectation<'a>, 'a) => unit = "toBe"
@send external toEqual: (expectation<'a>, 'a) => unit = "toEqual"
@send external toContain: (expectation<'a>, 'b) => unit = "toContain"
@send external toBeLessThan: (expectation<int>, int) => unit = "toBeLessThan"
@get external not_: expectation<'a> => expectation<'a> = "not"
@send external toHaveLength: (expectation<array<'a>>, int) => unit = "toHaveLength"
@send external toBeUndefined: expectation<'a> => unit = "toBeUndefined"
