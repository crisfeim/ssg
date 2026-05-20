import { watch, readFileSync, writeFileSync, mkdirSync, readdirSync, statSync } from "fs"
import { join, relative, dirname } from "path"
import { walk } from "./walker.js"
import { loadComponents, renderSlots } from "./components.js"
import { processShortcodes } from "./parser.js"
import { renderLayout } from "./layout.js"
import { process } from "./preprocessor.js"

const command = Bun.argv[2] === "build" ? "build" : "serve"
const srcArg = command === "build" ? Bun.argv[3] : Bun.argv[2]
const SRC = join(Bun.cwd, srcArg ?? ".")

const clients = new Set()

function notify(event) {
  for (const client of clients) {
    try { client.controller.enqueue(`data: ${event}\n\n`) }
    catch { clients.delete(client) }
  }
}

function urlFromChangedFile(filename) {
  const rel = filename.replace(/\\/g, "/")
  if (rel.endsWith("index.md")) {
    return "/" + rel.replace("index.md", "")
  }
  return "/" + rel.replace(".md", "")
}

async function generatePage(pagePath, isServing = false) {
  const files = walk(pagePath, SRC)
  const { slots, components } = await loadComponents(files.components)

  const md = readFileSync(pagePath, "utf8")
  const { html: expanded } = processShortcodes(md, components)
  const content = process(expanded)
  const renderedSlots = renderSlots(slots)

  const mainPath = files.main ? relative(SRC, files.main) : null
  const clientScript = mainPath
    ? `<script type="module" src="/${mainPath}"></script>`
    : ""

  const css = files.css.map(p => relative(SRC, p))
  const js = files.js.map(p => relative(SRC, p))

  return renderLayout({ content, slots: renderedSlots, css, js, clientScript })
}

function findPages(dir) {
  const pages = []
  for (const file of readdirSync(dir)) {
    const full = join(dir, file)
    if (statSync(full).isDirectory()) pages.push(...findPages(full))
    else if (file.endsWith(".md")) pages.push(full)
  }
  return pages
}

async function buildStatic() {
  const OUT = join(Bun.cwd, "dist")
  const pages = findPages(SRC)

  for (const pagePath of pages) {
    try {
      const html = await generatePage(pagePath, false)
      const rel = relative(SRC, pagePath)
      const outPath = join(OUT, rel.replace(/\.md$/, ".html").replace(/index\.html$/, "index.html"))
      mkdirSync(dirname(outPath), { recursive: true })
      writeFileSync(outPath, html)
      console.log(`Built: ${rel}`)
    } catch (e) {
      console.error(`Failed: ${relative(SRC, pagePath)}`, e)
    }
  }

  function copyAssets(dir) {
    for (const file of readdirSync(dir)) {
      const full = join(dir, file)
      if (statSync(full).isDirectory()) {
        copyAssets(full)
      } else if (file.match(/\.(css|js|mjs|png|jpg|jpeg|gif|webp|svg|ico|avif)$/)) {
        const rel = relative(SRC, full)
        const outPath = join(OUT, rel)
        mkdirSync(dirname(outPath), { recursive: true })
        writeFileSync(outPath, readFileSync(full))
      }
    }
  }

  copyAssets(SRC)
  console.log(`Done → dist/`)
}

function startServer() {
  watch(SRC, { recursive: true }, (_, filename) => {
    if (!filename) return
    if (filename.endsWith(".css")) {
      notify("css")
    } else if (filename.endsWith(".md")) {
      notify(urlFromChangedFile(filename))
    } else {
      // .mjs, .van.js, .js, etc → reload del artículo en curso
      notify("")
    }
  })

  Bun.serve({
    port: 3000,
    idleTimeout: 255,
    async fetch(req) {
      const url = new URL(req.url)

      if (url.pathname === "/reload") {
        return new Response(new ReadableStream({
          start(controller) {
            const client = { controller }
            clients.add(client)
            const timer = setInterval(() => {
              try { controller.enqueue(":heartbeat\n\n") }
              catch { clearInterval(timer); clients.delete(client) }
            }, 15000)
            req.signal.addEventListener("abort", () => {
              clearInterval(timer)
              clients.delete(client)
            })
          }
        }), {
          headers: {
            "Content-Type": "text/event-stream",
            "Cache-Control": "no-cache",
            "Connection": "keep-alive"
          }
        })
      }

      // Servir .mjs sin caché en dev para que el HMR siempre traiga el módulo fresco
      if (url.pathname.endsWith(".mjs")) {
        const filePath = join(SRC, url.pathname.split("?")[0])
        const file = Bun.file(filePath)
        if (!(await file.exists())) return new Response("Not found", { status: 404 })
        const src = await file.text()
        // Reescribir imports añadiendo timestamp para romper la caché del module registry
        const busted = src.replace(
          /from\s+["']([^"']+\.mjs)["']/g,
          (_, p) => `from "${p.split("?")[0]}?t=${Date.now()}"`
        )
        return new Response(busted, {
          headers: {
            "Content-Type": "text/javascript",
            "Cache-Control": "no-store"
          }
        })
      }

      if (url.pathname.match(/\.(css|js|png|jpg|jpeg|gif|webp|svg|ico|avif)$/)) {
        const file = Bun.file(join(SRC, url.pathname))
        if (await file.exists()) return new Response(file)
        return new Response("Not found", { status: 404 })
      }

      try {
        const pagePath = url.pathname.endsWith("/") || url.pathname === "/"
          ? join(SRC, url.pathname, "index.md")
          : join(SRC, url.pathname + ".md")
        const html = await generatePage(pagePath, true)
        return new Response(html, { headers: { "Content-Type": "text/html; charset=utf-8" } })
      } catch (e) {
        console.error("Error:", e)
        return new Response("Not found", { status: 404 })
      }
    }
  })

  console.log("Server running at http://localhost:3000")
}

if (command === "build") {
  await buildStatic()
} else {
  startServer()
}
