import { readFileSync, watch } from "fs"
import { join } from "path"
import miniVan from "mini-van-plate/van-plate"

const SRC = "./src"
const VANJS = `let e,t,r,o,l,s,n=Object.getPrototypeOf,i={isConnected:1},f={},h=n(i),u=n(n),a=(e,t,r,o)=>(e??(o?setTimeout(r,o):queueMicrotask(r),new Set)).add(t),d=(e,t,o)=>{let l=r;r=t;try{return e(o)}catch(e){return console.error(e),o}finally{r=l}},w=e=>e.filter(e=>e.t?.isConnected),c=e=>l=a(l,e,()=>{for(let e of l)e.o=w(e.o),e.l=w(e.l);l=s},1e3),_={get val(){return r?.i?.add(this),this.rawVal},get oldVal(){return r?.i?.add(this),this.h},set val(o){r?.u?.add(this),o!==this.rawVal&&(this.rawVal=o,this.o.length+this.l.length?(t?.add(this),e=a(e,this,v)):this.h=o)}},S=e=>({__proto__:_,rawVal:e,h:e,o:[],l:[]}),g=(e,t)=>{let r={i:new Set,u:new Set},l={f:e},s=o;o=[];let n=d(e,r,t);n=(n??document).nodeType?n:new Text(n);for(let e of r.i)r.u.has(e)||(c(e),e.o.push(l));for(let e of o)e.t=n;return o=s,l.t=n},y=(e,t=S(),r)=>{let l={i:new Set,u:new Set},s={f:e,s:t};s.t=r??o?.push(s)??i,t.val=d(e,l,t.rawVal);for(let e of l.i)l.u.has(e)||(c(e),e.l.push(s));return t},b=(e,...t)=>{for(let r of t.flat(1/0)){let t=n(r??0),o=t===_?g(()=>r.val):t===u?g(r):r;o!=s&&e.append(o)}return e},m=(e,t,...r)=>{let[{is:o,...l},...i]=n(r[0]??0)===h?r:[{},...r],a=e?document.createElementNS(e,t,{is:o}):document.createElement(t,{is:o});for(let[e,r]of Object.entries(l)){let o=t=>t?Object.getOwnPropertyDescriptor(t,e)??o(n(t)):s,l=t+","+e,i=f[l]??=o(n(a))?.set??0,h=e.startsWith("on")?(t,r)=>{let o=e.slice(2);a.removeEventListener(o,r),a.addEventListener(o,t)}:i?i.bind(a):a.setAttribute.bind(a,e),d=n(r??0);e.startsWith("on")||d===u&&(r=y(r),d=_),d===_?g(()=>(h(r.val,r.h),a)):h(r)}return b(a,i)},x=e=>({get:(t,r)=>m.bind(s,e,r)}),j=(e,t)=>t?t!==e&&e.replaceWith(t):e.remove(),v=()=>{let r=0,o=[...e].filter(e=>e.rawVal!==e.h);do{t=new Set;for(let e of new Set(o.flatMap(e=>e.l=w(e.l))))y(e.f,e.s,e.t),e.t=s}while(++r<100&&(o=[...t]).length);let l=[...e].filter(e=>e.rawVal!==e.h);e=s;for(let e of new Set(l.flatMap(e=>e.o=w(e.o))))j(e.t,g(e.f,e.t)),e.t=s;for(let e of l)e.h=e.rawVal};const van={tags:new Proxy(e=>new Proxy(m,x(e)),x()),hydrate:(e,t)=>j(e,g(t,e)),add:b,state:S,derive:y};`

let memoryHTML = ""
let clients = new Set()

function parseMarkdown(md) {
  return md
    .replace(/^### (.+)$/gm, "<h3>$1</h3>")
    .replace(/^## (.+)$/gm, "<h2>$1</h2>")
    .replace(/^# (.+)$/gm, "<h1>$1</h1>")
    .replace(/\*\*(.+?)\*\*/g, "<strong>$1</strong>")
    .replace(/_(.+?)_/g, "<em>$1</em>")
    .replace(/^(?!<[h|d])(.+)$/gm, "<p>$1</p>")
    .replace(/<p><\/p>/g, "")
}

function parseShortcodes(html) {
  const results = []
  const re = /\[([a-z][a-z0-9-]*)([^\]]*)\]/gi
  let match
  while ((match = re.exec(html)) !== null) {
    const raw = match[0], name = match[1], propsStr = match[2].trim(), props = {}
    const propRe = /([a-z][a-z0-9-]*)="([^"]*)"/gi
    let pm
    while ((pm = propRe.exec(propsStr)) !== null) props[pm[1]] = pm[2]
    results.push({ raw, name, props })
  }
  return results
}

async function generate() {
  try {
    const componentsPath = join(import.meta.dir, SRC, "components.js")
	globalThis.van = miniVan
    const components = await import(`${componentsPath}?t=${Date.now()}`)
    const md = readFileSync(join(import.meta.dir, SRC, "index.md"), "utf8")
    const clientCode = readFileSync(componentsPath, "utf8").replace(/^export\s+/gm, "")

    let html = parseMarkdown(md)
    const shortcodes = parseShortcodes(html)
    const dynamicComponents = []

    for (const { raw, name, props } of shortcodes) {
      const key = Object.keys(components).find(k => k.toLowerCase() === name.replace(/-/g, "").toLowerCase())
      if (!key) continue
      const comp = components[key]
      if (comp.dynamic) {
        const dataAttrs = Object.entries(props).map(([k, v]) => `data-${k}="${v}"`).join(" ")
        html = html.replace(raw, `<div data-component="${name}" ${dataAttrs}></div>`)
        if (!dynamicComponents.includes(name)) dynamicComponents.push(name)
      } else {
        html = html.replace(raw, comp(props).render())
      }
    }

    const registryEntries = dynamicComponents
      .map(name => {
        const key = Object.keys(components).find(k => k.toLowerCase() === name.replace(/-/g, "").toLowerCase())
        return `registry["${name}"] = ${key}`
      }).join("\n")

    const reloadScript = `<script>new EventSource('/reload').onmessage=()=>location.reload()</script>`

    const clientScript = `<script>${VANJS}\n${clientCode}\nconst registry={}\n${registryEntries}\ndocument.querySelectorAll('[data-component]').forEach(el=>{const name=el.dataset.component;const props=Object.fromEntries(Object.entries(el.dataset).filter(([k])=>k!=='component'));const comp=registry[name];if(comp)van.add(el,comp(props))})</script>`

    memoryHTML = `<!DOCTYPE html><html lang="en"><head><meta charset="UTF-8"></head><body>${html}${clientScript}${reloadScript}</body></html>`

    // Notificar con seguridad
    for (const client of clients) {
      try {
        client.controller.enqueue("data: update\n\n")
      } catch (e) {
        clients.delete(client)
      }
    }
  } catch (e) { console.error("Build failed:", e) }
}

await generate()
watch(SRC, { recursive: true }, () => generate())

Bun.serve({
  port: 3000,
  idleTimeout: 255, // Evita cierres prematuros
  fetch(req) {
    const url = new URL(req.url)

    if (url.pathname === "/reload") {
      return new Response(new ReadableStream({
        start(controller) {
          const client = { controller }
          clients.add(client)
          // Heartbeat para mantener conexión viva
          const timer = setInterval(() => {
            try { controller.enqueue(":heartbeat\n\n") } catch { 
              clearInterval(timer)
              clients.delete(client)
            }
          }, 15000)
          req.signal.addEventListener("abort", () => {
            clearInterval(timer)
            clients.delete(client)
          })
        }
      }), { headers: { "Content-Type": "text/event-stream", "Cache-Control": "no-cache", "Connection": "keep-alive" } })
    }

    if (url.pathname === "/") {
      return new Response(memoryHTML, { headers: { "Content-Type": "text/html; charset=utf-8" } })
    }
    return new Response("Not found", { status: 404 })
  }
})
