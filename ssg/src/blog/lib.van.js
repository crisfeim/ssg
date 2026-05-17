export const ArticleDate = ({ value }) => {
    const { time } = van.tags
    const iso = new Date(value).toISOString().split('T')[0]
    const date = new Date(value).toLocaleDateString('en-US', { month: 'long', year: 'numeric' })
    return time({id:"date", datetime: iso}, date)
}
