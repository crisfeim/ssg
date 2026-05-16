export const Hello = ({ name }) => {
  const { p, strong } = van.tags
  return p("Hello ", strong(name))
}

export const Header = () => {
  const { figure, img, p, a } = van.tags
    return a({ href: "/" }, figure({ "class": "avatar"}, img({
    "src": "/@shared/media/avatar.png",
    "loading": "lazy",
    "alt": "Author's picture"
  })))
}

export const Br = () => {
  const { br } = van.tags
  return br()
}

export const Image = ({ src }) => {
    const { figure, img } = van.tags;
    return figure(img({ "src": src }))
}

Image.dynamic = false;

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



const Dropcap = (letter) => {
  const { span } = van.tags;
  return span({ class: "dropcap" }, letter)
}

const { span } = van.tags

export const H = () => Dropcap("H")
export const T = () => Dropcap("T")

H.dynamic = false
T.dynamic = false
