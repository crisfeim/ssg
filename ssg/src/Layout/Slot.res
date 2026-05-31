type slot =
| Header(string)
| Pagehead(string)
| Pagefoot(string)
| Footer(string)

type t = {
	header?: slot,
	pagehead?: slot,
	pagefoot?: slot,
	footer?: slot
}

let _innerHTML = slot => {
  switch slot {
  | Header(html)   => `<header>${html}</header>`
  | Pagehead(html) => `<header>${html}</header>`
  | Pagefoot(html) => `<footer>${html}</footer>`
  | Footer(html)   => `<footer>${html}</footer>`
}
}

let innerHTML = slot => slot->Option.map(_innerHTML)->Option.getOr("")

/**
 * Makes each slot component from an array of components by calling
 * `component().render()` (mini-van-plate server API).
 */
let make = (components: array<Component.t>): t => {
  components->Array.reduce(
    {
      header: ?None,
      pagehead: ?None,
      pagefoot: ?None,
      footer: ?None,
    },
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
