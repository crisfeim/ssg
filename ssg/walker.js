import { readdirSync, statSync } from "fs"
import { join, dirname, relative } from "path"

const SRC = "./src"

/**
 * Dado el path absoluto de un index.md, devuelve todos los archivos
 * relevantes desde la raíz de SRC hasta el directorio de la página,
 * en orden de más general a más específico.
 *
 * Ejemplo para src/blog/some-article/index.md:
 * directorios recorridos: [src, src/blog, src/blog/some-article]
 */
export function walk(pagePath, srcRoot) {
  const srcAbs = srcRoot ?? join(import.meta.dir, SRC)
  const pageDir = dirname(pagePath)

  // Construir lista de directorios desde src hasta el directorio de la página
  const rel = relative(srcAbs, pageDir)
  const parts = rel === "" ? [] : rel.split("/")

  const dirs = [srcAbs]
  for (let i = 0; i < parts.length; i++) {
    dirs.push(join(srcAbs, ...parts.slice(0, i + 1)))
  }

  const result = { css: [], js: [], components: [] }

  for (const dir of dirs) {
    let files
    try {
      files = readdirSync(dir)
    } catch {
      continue
    }

    for (const file of files.sort()) {
      const full = join(dir, file)
      if (!statSync(full).isFile()) continue

      if (file.endsWith(".van.js")) {
        result.components.push(full)
      } else if (file.endsWith(".js")) {
        result.js.push(full)
      } else if (file.endsWith(".css")) {
        result.css.push(full)
      }
    }
  }

  return result
}