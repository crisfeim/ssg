// Loads .van.js component files and classifies them as either
// layout slots (Header, Footer, Pagehead, Pagefoot) or page components.

@module("mini-van-plate/van-plate") external miniVan: 'a = "default"
@val external globalThis: {..} = "globalThis"

type result = {
  slots: array<Component.t>,
  components: array<Component.t>,
}

let isSlot = (name: string): bool => ["Header", "Footer", "Pagehead", "Pagefoot"]->Array.includes(name)

/**
 * Imports all .van.js files in `componentPaths`, then splits the exported
 * functions into slots (layout positions) and components (shortcode targets).
 *
 * A cache-bustinag query string is appended so changes are picked up in dev.
 */

@val external import: string => promise<dict<'a>> = "import"

let asyncForEach = async (array, closure) => {
  for i in 0 to array->Array.length - 1 {
  	switch array->Array.get(i) {
   	| None => ()
    | Some(element) => await closure(element)
   }
  }
}

let load = async (paths: array<string>): result => {
	open Array
  globalThis["van"] = miniVan

  let slots = []
  let components = []

  await paths->asyncForEach(async path => {
	  forEach(await Component.getAll(path), component => {
			    if isSlot(component.name) {
						slots->push(component)
					} else {
	     			components->push(component)
			    }
		})
 })

 {slots, components}
}

/**
 * Renders each slot component to an HTML string by calling
 * `component().render()` (mini-van-plate server API).
 */
let renderSlots = (slots: array<Component.t>): dict<string> => {
  let rendered = dict{}
  slots->Array.forEach(slot => {
    let html = slot.implementation(dict{})->Component.render
    rendered->Dict.set(slot.name, html)
  })
  rendered
}
