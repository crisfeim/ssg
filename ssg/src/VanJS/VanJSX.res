@module("vanjs-core") external van: {..} = "default"

// Tipos requeridos por el transform JSX v4
type element = Jsx.element
type component<'props> = Jsx.component<'props>
type componentLike<'props, 'return> = Jsx.componentLike<'props, 'return>

// Implementación base
let jsxImpl = (tag: string, props: {..}) => {
  let tags = van["tags"]
  let elFn = %raw(`tags[tag]`)
  let p = %raw(`Object.assign({}, props)`)
  %raw(`if (p.className) { p.class = p.className; delete p.className; }`)
  let children = p["children"]
  %raw(`delete p.children`)
  if %raw(`Array.isArray(children)`) {
    %raw(`elFn(p, ...children)`)
  } else if %raw(`children !== undefined`) {
    %raw(`elFn(p, children)`)
  } else {
    %raw(`elFn(p)`)
  }
}

// Requerido: el transform llama a VanJSX.array cuando hay múltiples hijos
external array: array<element> => element = "%identity"

// Soporte de Fragment (<> </>)
type fragmentProps = {children?: element}
let jsxFragment: component<fragmentProps> = %raw(`(props) => props.children ?? []`)

// Para componentes personalizados (<MyComp />)
let jsx = jsxImpl
let jsxs = jsxImpl
let jsxKeyed = (tag, props, ~key as _=?, _) => jsxImpl(tag, props)
let jsxsKeyed = (tag, props, ~key as _=?, _) => jsxImpl(tag, props)

// Para etiquetas HTML (<div />, <span />, etc.)
module Elements = {
  type props = JsxDOM.domProps

  let jsx = jsxImpl
  let jsxs = jsxImpl
  let jsxKeyed = (tag, props, ~key as _=?, _) => jsxImpl(tag, props)
  let jsxsKeyed = (tag, props, ~key as _=?, _) => jsxImpl(tag, props)
}
