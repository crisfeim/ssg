@module("fs") external readFileSync: (string, string) => string = "readFileSync"
@module("path") external relative: (string, string) => string = "relative"

let vanJsSource = `const van = (() => {let e,t,r,o,l,s,n=Object.getPrototypeOf,i={isConnected:1},f={},h=n(i),u=n(n),a=(e,t,r,o)=>(e??(o?setTimeout(r,o):queueMicrotask(r),new Set)).add(t),d=(e,t,o)=>{let l=r;r=t;try{return e(o)}catch(e){return console.error(e),o}finally{r=l}},w=e=>e.filter(e=>e.t?.isConnected),c=e=>l=a(l,e,()=>{for(let e of l)e.o=w(e.o),e.l=w(e.l);l=s},1e3),_={get val(){return r?.i?.add(this),this.rawVal},get oldVal(){return r?.i?.add(this),this.h},set val(o){r?.u?.add(this),o!==this.rawVal&&(this.rawVal=o,this.o.length+this.l.length?(t?.add(this),e=a(e,this,v)):this.h=o)}},S=e=>({__proto__:_,rawVal:e,h:e,o:[],l:[]}),g=(e,t)=>{let r={i:new Set,u:new Set},l={f:e},s=o;o=[];let n=d(e,r,t);n=(n??document).nodeType?n:new Text(n);for(let e of r.i)r.u.has(e)||(c(e),e.o.push(l));for(let e of o)e.t=n;return o=s,l.t=n},y=(e,t=S(),r)=>{let l={i:new Set,u:new Set},s={f:e,s:t};s.t=r??o?.push(s)??i,t.val=d(e,l,t.rawVal);for(let e of l.i)l.u.has(e)||(c(e),e.l.push(s));return t},b=(e,...t)=>{for(let r of t.flat(1/0)){let t=n(r??0),o=t===_?g(()=>r.val):t===u?g(r):r;o!=s&&e.append(o)}return e},m=(e,t,...r)=>{let[{is:o,...l},...i]=n(r[0]??0)===h?r:[{},...r],a=e?document.createElementNS(e,t,{is:o}):document.createElement(t,{is:o});for(let[e,r]of Object.entries(l)){let o=t=>t?Object.getOwnPropertyDescriptor(t,e)??o(n(t)):s,l=t+","+e,i=f[l]??=o(n(a))?.set??0,h=e.startsWith("on")?(t,r)=>{let o=e.slice(2);a.removeEventListener(o,r),a.addEventListener(o,t)}:i?i.bind(a):a.setAttribute.bind(a,e),d=n(r??0);e.startsWith("on")||d===u&&(r=y(r),d=_),d===_?g(()=>(h(r.val,r.h),a)):h(r)}return b(a,i)},x=e=>({get:(t,r)=>m.bind(s,e,r)}),j=(e,t)=>t?t!==e&&e.replaceWith(t):e.remove(),v=()=>{let r=0,o=[...e].filter(e=>e.rawVal!==e.h);do{t=new Set;for(let e of new Set(o.flatMap(e=>e.l=w(e.l))))y(e.f,e.s,e.t),e.t=s}while(++r<100&&(o=[...t]).length);let l=[...e].filter(e=>e.rawVal!==e.h);e=s;for(let e of new Set(l.flatMap(e=>e.o=w(e.o))))j(e.t,g(e.f,e.t)),e.t=s;for(let e of l)e.h=e.rawVal};const van={tags:new Proxy(e=>new Proxy(m,x(e)),x()),hydrate:(e,t)=>j(e,g(t,e)),add:b,state:S,derive:y};return {tags:new Proxy(e=>new Proxy(m,x(e)),x()),hydrate:(e,t)=>j(e,g(t,e)),add:b,state:S,derive:y}
})()
`

@send external replaceRegExpBy: (string, RegExp.t, string) => string = "replace"
@new external makeRegex: (string, string) => RegExp.t = "RegExp"

let clientSrc = (componentPaths: array<string>): string => componentPaths
  ->Array.map(path => readFileSync(path, "utf8")->replaceRegExpBy(makeRegex("^export\\s+", "gm"), ""))
  ->Array.join("\n")

let clientScript = (
  dynamicComponents: array<string>,
  components: array<Component.t>,
  componentPaths: array<string>,
): string => {
	open Array

  if length(dynamicComponents) === 0 { "" } else {
 		let registryEntries = dynamicComponents
      ->map(name => {
        let match = components->find(component =>
            String.toLowerCase(component.name) === String.toLowerCase(name->replaceRegExpBy(makeRegex("-", "g"), ""))
          )
        switch match {
        | None => ""
        | Some(component) => `registry["${name}"] = ${component.implementation->Obj.magic}`
        }
      })
      ->join("\n")

    `<script>
${vanJsSource}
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
}

let generate = async (pagePath: string, srcRoot: string, ~isServing: bool): string => {
	let files = Walker.walk(pagePath, srcRoot)
  let {slots, components} = await ComponentLoader.load(files.components)

  let raw = readFileSync(pagePath, "utf8")
  let {md, dynamicComponents} = Shortcodes.render(raw, components)
  let html = Markdown.parse(md)
  let slots = ComponentLoader.renderSlots(slots)

  let clientScript = clientScript(dynamicComponents, components, files.components)

  let css = files.css->Array.map(p => relative(srcRoot, p))
  let js = files.js->Array.map(p => relative(srcRoot, p))

  Layout.render({content: html, slots, css, js, clientScript, isServing})
}
