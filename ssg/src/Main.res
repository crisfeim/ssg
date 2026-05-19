open VanJS

switch Document.getElementById("root") {
| Some(el) => add(el, Counter.init())->ignore
| None => add(Document.body, (p("Root element not found")))->ignore
}
