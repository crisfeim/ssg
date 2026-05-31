open Fs
open Path

/**
 * Returns all ancestor directories from src down to child path (inclusive).
 *
 * input : root="/proj/src", path="/proj/src/blog/post/index.md"
 * output: ["/proj/src", "/proj/src/blog", "/proj/src/blog/post"]
 */
let directoryAncestorsFrom = (page: string, root: string): array<string> => {
	open Array
 	open String

  switch root == dirname(page) {
  | true => [root]
  | false =>
    relative(root, dirname(page))
     	->split("/")
      ->reduce([root], (acc, part) => {
      		let path = join2(acc->last->Option.getUnsafe, part)
       		acc->push(path)
         	acc
      })
  }
 }

// ─── Helpers ────────────────────────────────────────────────────
let filePaths = (dir) => try { readdirSync(dir)->Array.map(f => join2(dir, f)) } catch { | _ => [] }

type fileKind =
| Component
| Js
| Css
| Unhandled

let kind = filePath => {
	open String
	let stat = try Some(filePath->statSync) catch { | _ => None }
	switch stat {
	| None => Unhandled
	| Some(s) =>
		if isFile(s) {
			if filePath->endsWith(".van.js") { Component } else
			if filePath->endsWith(".js")     { Js        } else
			if filePath->endsWith(".css")    { Css       } else { Unhandled }
		}
		else { Unhandled }
	}
}

/**
 * Given the absolute path of a page and the source root, returns all files
 * (css, js, components) in scope, ordered from most general to most specific.
 */
let walk = (path: string, root: string): PageAsset.t => {
	open Array

	let css = []
	let js = []
	let components = []

	path->directoryAncestorsFrom(root)
			->flatMap(filePaths)
			->forEach(fp => {
				switch fp->kind {
					| Component => components->push(fp)
					| Js        => js->push(fp)
					| Css       => css->push(fp)
					| Unhandled => ()
				}
	})

	{css, js, components}
}
