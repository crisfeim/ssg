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
    const mod = await import(`${path}?t=${Date.now()}`)

    for (const [key, value] of Object.entries(mod)) {
      if (typeof value !== "function") continue

      if (SLOTS.includes(key)) {
        slots[key] = value
      } else {
        components[key] = value
      }
    }
  }

  return { slots, components }
}

/**
 * Dado el objeto slots, renderiza cada slot a HTML string.
 */
export function renderSlots(slots) {
  const rendered = {}
  for (const [key, fn] of Object.entries(slots)) {
    rendered[key] = fn().render()
  }
  return rendered
}
