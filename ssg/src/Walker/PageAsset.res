/**
* Represents all assets (CSS, JS, and components) in scope for a given page,
* ordered from most general (root) to most specific (page directory). */
type t = {
	css: array<string>,
	js: array<string>,
	components: array<string>,
}
