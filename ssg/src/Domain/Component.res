type vanNode
@send external render: vanNode => string = "render"
type props = dict<string>

type t = {
	name: string,
	implementation: props => vanNode,
	isDynamic: bool
}
