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
