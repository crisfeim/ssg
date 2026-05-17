export const Header = () => {
  const { figure, img, p, a } = van.tags
    return a({ href: "/" }, figure({ class: "avatar"}, img({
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
    return figure(img({ src: src }))
}

const Dropcap = (letter) => {
  const { span } = van.tags;
  return span({ class: "dropcap" }, letter)
}

export const A = () => Dropcap("A")
export const B = () => Dropcap("B")
export const C = () => Dropcap("C")
export const D = () => Dropcap("D")
export const E = () => Dropcap("E")
export const F = () => Dropcap("F")
export const G = () => Dropcap("G")
export const H = () => Dropcap("H")
export const I = () => Dropcap("I")
export const J = () => Dropcap("J")
export const K = () => Dropcap("K")
export const L = () => Dropcap("L")
export const M = () => Dropcap("M")
export const N = () => Dropcap("N")
export const O = () => Dropcap("O")
export const P = () => Dropcap("P")
export const Q = () => Dropcap("Q")
export const R = () => Dropcap("R")
// export const S = () => Dropcap("S")
export const T = () => Dropcap("T")
export const U = () => Dropcap("U")
export const V = () => Dropcap("V")
export const W = () => Dropcap("W")
export const X = () => Dropcap("X")
export const Y = () => Dropcap("Y")
export const Z = () => Dropcap("Z")
