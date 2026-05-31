let hydrationPlaceholder = (name: string, props: dict<string>): string => {
	let dataAttrs =
		Dict.toArray(props)
		->Array.map(((k, v)) => `data-${k}="${v}"`)
		->Array.join(" ")
	`<div data-component="${name}" ${dataAttrs}></div>`
}

let render = (component: Component.t, props: dict<string>) => component.isDynamic
	? hydrationPlaceholder(component.name, props)
	: MiniVan.render(component, props)
