// opaque — these are JS functions
type vanNode
@send external render: vanNode => string = "render"
type props = dict<string>
type t = props => vanNode



// Get component
type result = {
	name: string,
	implementation: t
}

@val external import: string => promise<dict<'a>> = "import"

let getAll = async path => {
	let fingerPrinted = path => `${path}?t=${Date.now()->Float.toString}`
	let exports = await import(path->fingerPrinted)
	exports
		->Dict.toArray
		->Array.map(((name,value)) => { { name, implementation: value }})
		->Array.filter(element => { typeof(element.implementation) === #function })
}
