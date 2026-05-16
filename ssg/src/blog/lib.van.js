export const ArticleDate = ({ value }) => {
    const { time } = van.tags

    const date = new Date(value).toLocaleDateString('en-US', { month: 'long', year: 'numeric' })
    return time({id:"date"}, date)
}

ArticleDate.dynamic = false;
