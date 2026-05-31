open Regex

type result = {
	md: string,
	dynamicComponents: array<string>,
}

// ─── Normalization ───────────────────────────────────────────────────────────

let normalizeMultiline = (text: string): string => {
	let re = RegExp.fromStringWithFlags("\\[([A-Za-z][A-Za-z0-9-]*)\\n([\\s\\S]*?)\\]", ~flags="g")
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
	let fences = RegExp.fromStringWithFlags("```[\\s\\S]*?```", ~flags="g")
	let inline = RegExp.fromStringWithFlags("`[^`]*`", ~flags="g")
	text
	->String.replaceRegExp(fences, "")
	->String.replaceRegExp(inline, "")
}

// ─── Prop parsing ────────────────────────────────────────────────────────────

let parseQuotedProps = (propsStr: string): dict<string> => {
	let d = Dict.make()
	let re = RegExp.fromStringWithFlags("([a-z][a-z0-9-]*)=\"([^\"]*)\"", ~flags="gi")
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
	let re = RegExp.fromStringWithFlags("([a-z][a-z0-9-]*):([^]*?)(?=\\s+[a-z][a-z0-9-]*:|$)", ~flags="gi")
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
	let re = RegExp.fromStringWithFlags("\\[([A-Za-z][A-Za-z0-9-]*)([^\\]]*)\\](?!\\()", ~flags="g")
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

/**
* Creates a placeholder that will be used for later hydration of dynamic components
*/
let componentPlaceholder = (name: string, props: dict<string>): string => {
	let dataAttrs =
		Dict.toArray(props)
		->Array.map(((k, v)) => `data-${k}="${v}"`)
		->Array.join(" ")
	`<div data-component="${name}" ${dataAttrs}></div>`
}

let getComponent = (name: string, components: array<Component.t>): option<Component.t> => {
	let needle = name->String.replaceRegExp(RegExp.fromStringWithFlags("-", ~flags="g"), "")->String.toLowerCase
	components->Array.find(c => String.toLowerCase(c.name) === needle)
}

// ─── Public API ──────────────────────────────────────────────────────────────

let render = (md: string, components: array<Component.t>): result => {
	let shortcodes = parse(md)
	let dynamicComponents = []
	let md = ref(md)

	shortcodes->Array.forEach(({raw, name, props}) => {
		switch getComponent(name, components) {
		| None => Console.warn(`Component not found: ${name}`)
		| Some(comp) =>
			let isDynamic: bool = comp->Obj.magic->Dict.get("dynamic")->Option.getOr(false)
			if isDynamic {
				md := String.replace(md.contents, raw, componentPlaceholder(name, props))
				if !(Array.includes(dynamicComponents, name)) {
					Array.push(dynamicComponents, name)
				}
			} else {
				let rendered: string = MiniVan.render(comp, props)
				md := String.replace(md.contents, raw, rendered)
			}
		}
	})

	{md: md.contents, dynamicComponents}
}
