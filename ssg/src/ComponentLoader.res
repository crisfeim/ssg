// Loads .van.js component files and classifies them as either
// layout slots (Header, Footer, Pagehead, Pagefoot) or page components.
open Foundation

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
let load = async (paths: array<string>): result => {
	open Array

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
