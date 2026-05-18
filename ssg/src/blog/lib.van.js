export const ArticleDate = ({ value }) => {
    const { time } = van.tags
    const iso = new Date(value).toISOString().split('T')[0]
    const date = new Date(value).toLocaleDateString('en-US', { month: 'long', year: 'numeric' })
    return time({id:"date", datetime: iso}, date)
}

export const Pagefoot = () => {
    const { footer, a, img } = van.tags
    return footer({id: "info"},
      a({href: "/", class: "avatar"},
        img({src: "/@shared/media/avatar.png", alt: "Author avatar"}),
      ),
      a({href: "https://www.linkedin.com/in/crisfeim/"},
        "Connect on LinkedIn",
      ),
    )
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
export const S = () => Dropcap("S")
export const T = () => Dropcap("T")
export const U = () => Dropcap("U")
export const V = () => Dropcap("V")
export const W = () => Dropcap("W")
export const X = () => Dropcap("X")
export const Y = () => Dropcap("Y")
export const Z = () => Dropcap("Z")
