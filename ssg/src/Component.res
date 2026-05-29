// opaque — these are JS functions
type vanNode
@send external render: vanNode => string = "render"
type props = dict<string>
type t = props => vanNode
