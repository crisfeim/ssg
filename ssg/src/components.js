export const Hello = ({ name }) => {
  return `<p class="hello">Hello, <strong>${name}</strong>!</p>`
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


