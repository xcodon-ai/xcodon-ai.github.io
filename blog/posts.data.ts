import { createContentLoader } from 'vitepress'

export interface Post {
  title: string
  url: string
  /** YYYY-MM-DD, for sorting and the datetime attribute. */
  date: string
  /** The date as people read it, for example "4 December 2026". */
  dateText: string
  description: string
}

/** YAML reads `date: 2026-12-04` as a Date at midnight UTC; keep it in UTC so it stays that day. */
function isoDate(value: unknown): string {
  if (value instanceof Date) return value.toISOString().slice(0, 10)
  return String(value ?? '').slice(0, 10)
}

function readableDate(iso: string): string {
  const d = new Date(`${iso}T00:00:00Z`)
  if (Number.isNaN(d.getTime())) return iso
  return d.toLocaleDateString('en-GB', { day: 'numeric', month: 'long', year: 'numeric', timeZone: 'UTC' })
}

declare const data: Post[]
export { data }

/** Every Markdown file in blog/ except the index, newest first. */
export default createContentLoader('blog/*.md', {
  transform(raw): Post[] {
    return raw
      .filter((page) => !page.url.endsWith('/blog/'))
      .map((page) => {
        const date = isoDate(page.frontmatter.date)
        return {
          title: page.frontmatter.title,
          url: page.url,
          date,
          dateText: readableDate(date),
          description: page.frontmatter.description ?? '',
        }
      })
      .sort((a, b) => b.date.localeCompare(a.date))
  },
})
