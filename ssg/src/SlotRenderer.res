let _innerHTML = slot => {
	open Slots
  switch slot {
  | Header(html)   => `<header>${html}</header>`
  | Pagehead(html) => `<header>${html}</header>`
  | Pagefoot(html) => `<footer>${html}</footer>`
  | Footer(html)   => `<footer>${html}</footer>`
}
}

let innerHTML = slot => slot->Option.map(_innerHTML)->Option.getOr("")

/**
 * Renders each slot component to an HTML string by calling
 * `component().render()` (mini-van-plate server API).
 */
let render = (components: array<Component.t>): Slots.t => {

  components->Array.reduce(
    {
      header: ?None,
      pagehead: ?None,
      pagefoot: ?None,
      footer: ?None,
    }: Slots.t,
    (acc, component) => {
      let html = component.implementation(dict{})->Component.render

      switch component.name {
      | "Header"   => {...acc, header  : Header(html)  }
      | "Pagehead" => {...acc, pagehead: Pagehead(html)}
      | "Pagefoot" => {...acc, pagefoot: Pagefoot(html)}
      | "Footer"   => {...acc, footer  : Footer(html)  }
      | _ => acc
      }
    }
  )
}
