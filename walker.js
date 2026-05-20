import { readdirSync, statSync } from "fs"
import { join, dirname, relative } from "path"

/**
 * Dado el path absoluto de un index.md, devuelve todos los archivos
 * (js, componentes, css y main) que están en el scope de esa página,
 * en orden de más scope más general a más específico.
 *
 * Ejemplo para src/blog/some-article/index.md:
 * directorios recorridos: [src, src/blog, src/blog/some-article]
 */
export function walk(pagePath, srcRoot) {
  const dirs = directoryList(srcRoot, pagePath)
  const pageDir = dirname(pagePath)
  const result = { css: [], js: [], components: [], main: null }

  for (const dir of dirs) {
    try {
      for (const filename of readdirSync(dir).sort()) {
        const filePath = join(dir, filename)
        if (!statSync(filePath).isFile()) continue
        if (isComponent(filePath)) {
          result.components.push(filePath)
        } else if (isMain(filePath) && dir === pageDir) {
          result.main = filePath
        } else if (isJs(filePath)) {
          result.js.push(filePath)
        } else if (isCss(filePath)) {
          result.css.push(filePath)
        }
      }
    } catch {
      continue
    }
  }
  return result
}

const isComponent = (filePath) => filePath.endsWith(".van.js")
const isMain     = (filePath) => filePath.endsWith("Main.mjs")
const isJs       = (filePath) => filePath.endsWith(".js") && !filePath.endsWith(".mjs")
const isCss      = (filePath) => filePath.endsWith(".css")

/**
 * Dado el path absoluto de un index.md, devuelve la lista de todos los
 * directorios intermedios desde srcRoot hasta el directorio de la página.
 *
 * Ejemplo para /Users/<user>/src/blog/some-article/index.md:
 * devuelve: [
 *   /Users/<user>/src,
 *   /Users/<user>/src/blog,
 *   /Users/<user>/src/blog/some-article
 * ]
 */
const directoryList = (srcRoot, pagePath) => {
  const pageDir = dirname(pagePath)
  const rel = relative(srcRoot, pageDir)
  const parts = rel === "" ? [] : rel.split("/")
  const dirs = [srcRoot]
  for (let i = 0; i < parts.length; i++) {
    dirs.push(join(srcRoot, ...parts.slice(0, i + 1)))
  }
  return dirs
}
