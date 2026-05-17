import miniVan from "mini-van-plate/van-plate"

// Slots reservados y el tag HTML al que mapean
const SLOTS = ["Header", "Footer", "Pagehead", "Pagefoot"]

/**
 * Dado el resultado del walker, importa todos los archivos .van.js
 * y devuelve:
 * - slots: { Header: fn, Pagefoot: fn, ... }  → componentes de layout
 * - components: { Counter: fn, Hello: fn, ... } → componentes para shortcodes
 */
export async function loadComponents(componentPaths) {
  globalThis.van = miniVan

  const slots = {}
  const components = {}

  for (const path of componentPaths) {
    const exports = await import(`${path}?t=${Date.now()}`)

    for (const [name, component] of Object.entries(exports)) {
      if (typeof component !== "function") continue

      if (isSlot(name)) {
        slots[name] = component
      } else {
        components[name] = component
      }
    }
  }

  return { slots, components }
}

const isSlot = (componentName) => { return SLOTS.includes(componentName) }
/**
 * Dado el objeto slots, renderiza cada slot a HTML string.
 */
export function renderSlots(slots) {
  const rendered = {}
  for (const [name, component] of Object.entries(slots)) {
    rendered[name] = component().render()
  }
  return rendered
}
