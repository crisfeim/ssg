type vanNode
@send external render: vanNode => string = "render"
type props = dict<string>

type t = {
	name: string,
	implementation: props => vanNode,
	isDynamic: bool
}

let getBy = (components: array<t>, name: string): option<t> => {
	let needle = name->String.replaceRegExp(Regex.make("-", ~flags="g"), "")->String.toLowerCase
	components->Array.find(comp => comp.name->String.toLowerCase === needle)
}
