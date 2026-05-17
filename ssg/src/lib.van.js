export const Header = () => {
  const { figure, img, p, a } = van.tags
    return a({ href: "/" }, figure({ class: "avatar"}, img({
    "src": "/@shared/media/avatar.png",
    "loading": "lazy",
    "alt": "Author's picture"
  })))
}

export const Wrapper = () => {
    return Counter()
}

Wrapper.dynamic = false

export const Br = () => {
  const { br } = van.tags
  return br()
}

export const Image = ({ src }) => {
    const { figure, img } = van.tags;
    return figure(img({ src: src }))
}

Image.dynamic = false;

const Dropcap = (letter) => {
  const { span } = van.tags;
  return span({ class: "dropcap" }, letter)
}

const { span } = van.tags

export const H = () => Dropcap("H")
export const T = () => Dropcap("T")

H.dynamic = false
T.dynamic = false
