/**
 * Renders each slot component to an HTML string by calling
 * `component().render()` (mini-van-plate server API).
 */
let render = (slots: array<Component.t>): dict<string> => {
  let rendered = dict{}
  slots->Array.forEach(slot => {
    let html = slot.implementation(dict{})->Component.render
    rendered->Dict.set(slot.name, html)
  })
  rendered
}
