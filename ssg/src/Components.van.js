export const Hello = ({ name }) => {
  const { p, strong } = van.tags
  return p("Hello ", strong(name))
}

export const Header = () => {
  const { p } = van.tags
  return p("This is my header")
}

export const Counter = ({ start = "0" }) => {
  const count = van.state(Number(start))
  const { div, button, span } = van.tags
  return div(
    span(() => count.val),
    button({ onclick: () => count.val++ }, "+"),
    button({ onclick: () => count.val-- }, "-"),
  )
}

export const VanCounter = ({ start = "0" })  => {
  const counter = van.state(Number(start))
  const { button, span } = van.tags
  return span(
    "❤️ ", counter, " ",
    button({onclick: () => ++counter.val}, "👍"),
    button({onclick: () => --counter.val}, "👎"),
  )
}

Hello.dynamic = false
Counter.dynamic = true
VanCounter.dynamic = true


