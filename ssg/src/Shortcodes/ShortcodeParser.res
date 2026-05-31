// Helpers
let normalizeMultiline = (text: string): string => {
	let re = Regex.make("\\[([A-Za-z][A-Za-z0-9-]*)\\n([\\s\\S]*?)\\]", ~flags="g")
	text->Regex.replace(re, (_, name, body) => {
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
	let fences = Regex.make("```[\\s\\S]*?```", ~flags="g")
	let inline = Regex.make("`[^`]*`", ~flags="g")
	text
	->String.replaceRegExp(fences, "")
	->String.replaceRegExp(inline, "")
}

let parseQuotedProps = (propsStr: string): dict<string> => {
	let d = Dict.make()
	let re = Regex.make("([a-z][a-z0-9-]*)=\"([^\"]*)\"", ~flags="gi")
	let continue = ref(true)
	while continue.contents {
		switch Regex.exec(re, propsStr) {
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
	let re = Regex.make("([a-z][a-z0-9-]*):([^]*?)(?=\\s+[a-z][a-z0-9-]*:|$)", ~flags="gi")
	let continue = ref(true)
	while continue.contents {
		switch Regex.exec(re, propsStr) {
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

let parse = (text: string): array<Shortcode.t> => {
	let normalized = normalizeMultiline(text)
	let stripped = stripCode(normalized)
	let results = []
	let re = Regex.make("\\[([A-Za-z][A-Za-z0-9-]*)([^\\]]*)\\](?!\\()", ~flags="g")
	let continue = ref(true)
	while continue.contents {
		switch Regex.exec(re, stripped) {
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
				Array.push(results, {raw, name, props}: Shortcode.t)
			| _ => ()
			}
		}
	}
	results
}
