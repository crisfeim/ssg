open ShortcodeParser

type result = {
	md: string,
	dynamicComponents: array<string>,
}

let render = (md: string, components: array<Component.t>): result => {
	open Array
	let shortcodes = parse(md)
	let dynamicComponents = []
	let md = ref(md)

	shortcodes->forEach(({raw, name, props}) => {
		switch components->Component.getBy(name) {
		| None => Console.warn(`Component not found: ${name}`)
		| Some(comp) =>
			md := md.contents->String.replace(raw, comp->ComponentRenderer.render(props))
			if comp.isDynamic  && !(dynamicComponents->includes(name)) {
					dynamicComponents->push(name)
			}
		}
	})

	{md: md.contents, dynamicComponents}
}
