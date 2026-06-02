type result = {
  slots: array<Component.t>,
  components: array<Component.t>,
}

// Helpers
let isSlot    = name => ["Header", "Footer", "Pagehead", "Pagefoot"]->Array.includes(name)
let isDynamic = comp => comp->Obj.magic->Dict.get("dynamic")->Option.getOr(false)

let loadComponents = async (path): array<Component.t> => {
	let timestamped = `${path}?t=${Date.now()->Float.toString}`
	let exports = await Bun.import(timestamped)
	exports
		->Dict.toArray
		->Array.map(((name,implementation)): Component.t => { name, implementation, isDynamic: isDynamic(implementation) })
		->Array.filter(element => typeof(element.implementation) === #function )
}

/**
 * Imports all .van.js files in `componentPaths`, then splits the exported
 * functions into slots (layout positions) and components (shortcode targets).
 *
 */
let load = async (paths: array<string>): result => {
	open Array
	open Foundation

  let slots = []
  let components = []

  await paths->asyncForEach(async path => {
	  forEach(await path->loadComponents, component => {
	    if isSlot(component.name) {
				slots->push(component)
			} else {
   			components->push(component)
	    }
		})
 })

 {slots, components}
}
