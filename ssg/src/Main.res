open VanJS

switch Document.getElementById("root") {
| Some(el) => add(el, Counter.init({ start: 1 }))->ignore
| None => add(Document.body, (p("Root element not found")))->ignore
}
