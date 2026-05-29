// Components.res
// Loads .van.js component files and classifies them as either
// layout slots (Header, Footer, Pagehead, Pagefoot) or page components.

@module("mini-van-plate/van-plate") external miniVan: 'a = "default"
@val external globalThis: {..} = "globalThis"

// opaque — these are JS functions
type vanNode
@send external render: vanNode => string = "render"
type props = dict<string>
type component = props => vanNode

type result = {
    slots: dict<component>,
    components: dict<component>,
}

let isSlot = (name: string): bool => ["Header", "Footer", "Pagehead", "Pagefoot"]->Array.includes(name)

/**
 * Imports all .van.js files in `componentPaths`, then splits the exported
 * functions into slots (layout positions) and components (shortcode targets).
 *
 * A cache-bustinag query string is appended so changes are picked up in dev.
 */

 @val external import: string => promise<dict<'a>> = "import"

let loadComponents = async (componentPaths: array<string>): result => {
  globalThis["van"] = miniVan

  let slots = dict{}
  let components = dict{}

  for i in 0 to Array.length(componentPaths) - 1 {
    let path = Array.getUnsafe(componentPaths, i)
    let url = `${path}?t=${Date.now()->Float.toString}`

    // Dynamic import — returns a JS module object
    let exports = (await import(url))->Dict.toArray

    exports->Array.forEach(((name, value)) => {
      // Only register exported functions
      if %raw(`typeof value === "function"`) {
        let implementation: component = value
        if isSlot(name) {
          slots->Dict.set(name, implementation)
        } else {
          components->Dict.set(name, implementation)
        }
      }
    })
  }

  {slots, components}
}

/**
 * Renders each slot component to an HTML string by calling
 * `component().render()` (mini-van-plate server API).
 */
let renderSlots = (slots: dict<component>): dict<string> => {
    let rendered = dict{}
    slots->Dict.toArray->Array.forEach(((name, comp)) => {
        let html = comp(dict{})->render
        rendered->Dict.set(name, html)
    })
    rendered
}
