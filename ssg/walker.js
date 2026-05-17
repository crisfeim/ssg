import { readdirSync, statSync } from "fs"
import { join, dirname, relative } from "path"
import { resourceLimits } from "worker_threads"

const SRC = "./src"

/**
 * Dado el path absoluto de un index.md, devuelve todos los archivos
 * (js, componentes y css) que están en el scope de esa página,
 * en orden de más scope más general a más específico.
 *
 * Ejemplo para src/blog/some-article/index.md:
 * directorios recorridos: [src, src/blog, src/blog/some-article]
 */
export function walk(pagePath, srcRoot) {

  // Construir lista de directorios desde src hasta el directorio de la página
  const dirs = directoryList(srcRoot, pagePath)

  const result = { css: [], js: [], components: [] }

  for (const dir of dirs) {
    try {
        for (const filename of readdirSync(dir).sort()) {
          const filePath = join(dir, filename)
          if (!statSync(filePath).isFile()) continue

          if (isComponent(filePath)) {
            result.components.push(filePath)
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

const isComponent = (filePath) => { return filePath.endsWith(".van.js") }
const isJs = (filePath) => { return filePath.endsWith(".js") }
const isCss = (filePath) => { return filePath.endsWith(".css") }

/**
 * Dado el path absoluto de un index.md, devuelve la lista de todos los
 * directorios intermedios desde SRC hasta el directorio de la página
 *
 * Ejemplo para /Users/<user>/src/blog/some-article/index.md:
 * devuelve: [
 *  Users/<user>/src,
 *  Users/<user>/src/blog,
 *  Users/<user>/src/blog/some-article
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
