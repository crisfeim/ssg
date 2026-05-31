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

module Slots = {

	type t =
	| Header(string)
	| Pagehead(string)
	| Pagefoot(string)
	| Footer(string)

	type raw = {
		header?: Component.t,
		pageheader?: Component.t,
		pagefoot?: Component.t,
		footer?: Component.t
	}

	type rendered = {
		header?: t,
		pageheader?: t,
		pagefoot?: t,
		footer?: t
	}

	let render = (slots: raw): rendered => {
		open Option
		{
		  header		: ?slots.header    ->map(s => Header  (s.implementation(dict{})->Component.render)),
		  pageheader: ?slots.pageheader->map(s => Pagehead(s.implementation(dict{})->Component.render)),
		  pagefoot  : ?slots.pagefoot  ->map(s => Pagefoot(s.implementation(dict{})->Component.render)),
		  footer    : ?slots.footer    ->map(s => Footer  (s.implementation(dict{})->Component.render)),
		}
	}
}
