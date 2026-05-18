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

const VANJS = `const van = (() => {let e,t,r,o,l,s,n=Object.getPrototypeOf,i={isConnected:1},f={},h=n(i),u=n(n),a=(e,t,r,o)=>(e??(o?setTimeout(r,o):queueMicrotask(r),new Set)).add(t),d=(e,t,o)=>{let l=r;r=t;try{return e(o)}catch(e){return console.error(e),o}finally{r=l}},w=e=>e.filter(e=>e.t?.isConnected),c=e=>l=a(l,e,()=>{for(let e of l)e.o=w(e.o),e.l=w(e.l);l=s},1e3),_={get val(){return r?.i?.add(this),this.rawVal},get oldVal(){return r?.i?.add(this),this.h},set val(o){r?.u?.add(this),o!==this.rawVal&&(this.rawVal=o,this.o.length+this.l.length?(t?.add(this),e=a(e,this,v)):this.h=o)}},S=e=>({__proto__:_,rawVal:e,h:e,o:[],l:[]}),g=(e,t)=>{let r={i:new Set,u:new Set},l={f:e},s=o;o=[];let n=d(e,r,t);n=(n??document).nodeType?n:new Text(n);for(let e of r.i)r.u.has(e)||(c(e),e.o.push(l));for(let e of o)e.t=n;return o=s,l.t=n},y=(e,t=S(),r)=>{let l={i:new Set,u:new Set},s={f:e,s:t};s.t=r??o?.push(s)??i,t.val=d(e,l,t.rawVal);for(let e of l.i)l.u.has(e)||(c(e),e.l.push(s));return t},b=(e,...t)=>{for(let r of t.flat(1/0)){let t=n(r??0),o=t===_?g(()=>r.val):t===u?g(r):r;o!=s&&e.append(o)}return e},m=(e,t,...r)=>{let[{is:o,...l},...i]=n(r[0]??0)===h?r:[{},...r],a=e?document.createElementNS(e,t,{is:o}):document.createElement(t,{is:o});for(let[e,r]of Object.entries(l)){let o=t=>t?Object.getOwnPropertyDescriptor(t,e)??o(n(t)):s,l=t+","+e,i=f[l]??=o(n(a))?.set??0,h=e.startsWith("on")?(t,r)=>{let o=e.slice(2);a.removeEventListener(o,r),a.addEventListener(o,t)}:i?i.bind(a):a.setAttribute.bind(a,e),d=n(r??0);e.startsWith("on")||d===u&&(r=y(r),d=_),d===_?g(()=>(h(r.val,r.h),a)):h(r)}return b(a,i)},x=e=>({get:(t,r)=>m.bind(s,e,r)}),j=(e,t)=>t?t!==e&&e.replaceWith(t):e.remove(),v=()=>{let r=0,o=[...e].filter(e=>e.rawVal!==e.h);do{t=new Set;for(let e of new Set(o.flatMap(e=>e.l=w(e.l))))y(e.f,e.s,e.t),e.t=s}while(++r<100&&(o=[...t]).length);let l=[...e].filter(e=>e.rawVal!==e.h);e=s;for(let e of new Set(l.flatMap(e=>e.o=w(e.o))))j(e.t,g(e.f,e.t)),e.t=s;for(let e of l)e.h=e.rawVal};const van={tags:new Proxy(e=>new Proxy(m,x(e)),x()),hydrate:(e,t)=>j(e,g(t,e)),add:b,state:S,derive:y};return {tags:new Proxy(e=>new Proxy(m,x(e)),x()),hydrate:(e,t)=>j(e,g(t,e)),add:b,state:S,derive:y}
})()`

const clients = new Set()

function notify(event) {
  for (const client of clients) {
    try { client.controller.enqueue(`data: ${event}\n\n`) }
    catch { clients.delete(client) }
  }
}

function clientSrc(componentPaths) {
  return componentPaths
    .map(path => readFileSync(path, "utf8").replace(/^export\s+/gm, ""))
    .join("\n")
}

function buildClientScript(dynamicComponents, components, componentPaths) {
  if (dynamicComponents.length === 0) return ""

  const registryEntries = dynamicComponents
    .map(name => {
      const key = Object.keys(components).find(k => k.toLowerCase() === name.replace(/-/g, "").toLowerCase())
      return `registry["${name}"] = ${key}`
    })
    .join("\n")

  return `<script>
${VANJS}
${clientSrc(componentPaths)}
const registry = {}
${registryEntries}
document.querySelectorAll('[data-component]').forEach(el => {
  const name = el.dataset.component
  const props = Object.fromEntries(
    Object.entries(el.dataset).filter(([k]) => k !== 'component')
  )
  const comp = registry[name]
  if (comp) van.add(el, comp(props))
})
</script>`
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
  const { html: expanded, dynamicComponents } = processShortcodes(md, components)
  const content = process(expanded)
  const renderedSlots = renderSlots(slots)
  const clientScript = isServing
    ? buildClientScript(dynamicComponents, components, files.components)
    : buildClientScript(dynamicComponents, components, files.components).replace(
        /<script id="__hmr__">[\s\S]*?<\/script>/,
        ""
      )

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

  // Copiar assets estáticos
  function copyAssets(dir) {
    for (const file of readdirSync(dir)) {
      const full = join(dir, file)
      if (statSync(full).isDirectory()) {
        copyAssets(full)
      } else if (file.match(/\.(css|js|png|jpg|jpeg|gif|webp|svg|ico|avif)$/)) {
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
