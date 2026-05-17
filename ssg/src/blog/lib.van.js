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
