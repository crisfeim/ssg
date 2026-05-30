// Loads .van.js component files and classifies them as either
// layout slots (Header, Footer, Pagehead, Pagefoot) or page components.

@module("mini-van-plate/van-plate") external miniVan: 'a = "default"
@val external globalThis: {..} = "globalThis"

type result = {
  slots: dict<Component.t>,
  components: dict<Component.t>,
}

let isSlot = (name: string): bool => ["Header", "Footer", "Pagehead", "Pagefoot"]->Array.includes(name)

/**
 * Imports all .van.js files in `componentPaths`, then splits the exported
 * functions into slots (layout positions) and components (shortcode targets).
 *
 * A cache-bustinag query string is appended so changes are picked up in dev.
 */

@val external import: string => promise<dict<'a>> = "import"

let load = async (componentPaths: array<string>): result => {
	open Array
  globalThis["van"] = miniVan

  let slots = dict{}
  let components = dict{}

  for i in 0 to componentPaths->length - 1 {
  	let path = componentPaths->getUnsafe(i)
   	let url = `${path}?t=${Date.now()->Float.toString}`

  	let exports = (await import(url))->Dict.toArray

	  exports->forEach(((name, value)) => {
			if typeof(value) === #function {
				let implementation: Component.t = value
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
let renderSlots = (slots: dict<Component.t>): dict<string> => {
  let rendered = dict{}
  slots->Dict.toArray->Array.forEach(((name, comp)) => {
    let html = comp(dict{})->Component.render
    rendered->Dict.set(name, html)
  })
  rendered
}
