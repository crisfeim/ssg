type vanNode
@send external render: vanNode => string = "render"
type props = dict<string>

type t = {
	name: string,
	implementation: props => vanNode
}

@val external import: string => promise<dict<'a>> = "import"

let getInModule = async path => {
	let fingerPrinted = `${path}?t=${Date.now()->Float.toString}`
	let exports = await import(fingerPrinted)
	exports
		->Dict.toArray
		->Array.map(((name,implementation)) => { name, implementation })
		->Array.filter(element => typeof(element.implementation) === #function )
}
