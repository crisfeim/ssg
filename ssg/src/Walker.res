// Walker.res
// Traverses the directory tree from srcRoot up to the page's directory,
// collecting .css, .js, and .van.js files in scope order.

module Result = {
    type t = {
        css: array<string>,
        js: array<string>,
        components: array<string>,
    }
}

// ─── Node / Bun externals ────────────────────────────────────────────────────

@module("fs") external readdirSync: string => array<string> = "readdirSync"

type statResult
@module("fs") external statSync: string => statResult = "statSync"
@send external isFile: statResult => bool = "isFile"

@module("path") external join2: (string, string) => string = "join"
@module("path") external join3: (string, string, string) => string = "join"
@module("path") external dirname: string => string = "dirname"
@module("path") external relative: (string, string) => string = "relative"

// ─── Helpers ─────────────────────────────────────────────────────────────────

let isComponent = (filePath: string) => String.endsWith(filePath, ".van.js")
let isJs = (filePath: string) => String.endsWith(filePath, ".js") && !isComponent(filePath)
let isCss = (filePath: string) => String.endsWith(filePath, ".css")

/**
 * Returns all ancestor directories from srcRoot down to pageDir (inclusive).
 *
 * Example for srcRoot="/proj/src" and pagePath="/proj/src/blog/post/index.md":
 *   ["/proj/src", "/proj/src/blog", "/proj/src/blog/post"]
 */
let directoryList = (srcRoot: string, pagePath: string): array<string> => {
  let pageDir = dirname(pagePath)
  let rel = relative(srcRoot, pageDir)
  let parts = rel === "" ? [] : String.split(rel, "/")

  let dirs = [srcRoot]
  let _ = parts->Array.reduceWithIndex(srcRoot, (acc, part, _i) => {
    let next = join2(acc, part)
    let _ = Array.push(dirs, next)
    next
  })
  dirs
}

/**
 * Given the absolute path of a page and the source root, returns all files
 * (css, js, components) in scope, ordered from most general to most specific.
 */
let walk = (pagePath: string, srcRoot: string): Result.t => {
  let dirs = directoryList(srcRoot, pagePath)

  let css = []
  let js = []
  let components = []

  dirs->Array.forEach(dir => {
    let files =
      try {
        readdirSync(dir)
            ->Array.map(f => join2(dir, f))
            ->Belt.SortArray.stableSortBy((a, b) => compare(a, b)
        )
      } catch { | _ => [] }

    files->Array.forEach(filePath => {
      let stat = try Some(statSync(filePath)) catch {| _ => None}
      switch stat {
      | None => ()
      | Some(s) =>
        if isFile(s) {
          if isComponent(filePath) {
            let _ = Array.push(components, filePath)
          } else if isJs(filePath) {
            let _ = Array.push(js, filePath)
          } else if isCss(filePath) {
            let _ = Array.push(css, filePath)
          }
        }
      }
    })
  })

  {css, js, components}
}
