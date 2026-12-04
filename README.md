# xcodon-ai.github.io

The xcodon website and user documentation, built with VitePress and served at
<https://xcodon-ai.github.io/>. The code lives in [xcodon-ai/xcodon](https://github.com/xcodon-ai/xcodon);
developer notes stay there in `docs/development.md`.

## Work on the site

```bash
npm ci
npm run dev      # local preview
npm run build    # output: .vitepress/dist
```

Every push to `main` builds and deploys the site through `.github/workflows/deploy.yml`
(Settings → Pages → Source: GitHub Actions).

## Pages

The pages are the Markdown files at the repository root (`index.md` is the home page).
`config-reference.md` is generated from xcodon's config models; from an xcodon checkout next to
this repository, run:

```bash
python scripts/gen_config_reference.py
```

## Home page

`index.md` only mounts the `XHome` component; the page itself is
`.vitepress/theme/XHome.vue`. Brand colours and the dark/light tokens it uses are in
`.vitepress/theme/custom.css`.

The product window plays `public/media/xcodon-demo.mp4` (with `xcodon-demo-poster.png`). If the
video fails to load, the poster image shows instead.

## Blog

Posts are the Markdown files in `blog/`. Each one needs `title`, `date` (YYYY-MM-DD) and
`description` in its frontmatter. `blog/index.md` lists them newest first, through the data loader
`blog/posts.data.ts`.

## Brand

`public/brand/` holds the logo files: `xcodon-mark.png` (the helix "x", transparent),
`xcodon-logo.png` (the full wordmark, for light backgrounds), the favicons and `og-image.png`
(the social preview). The nav shows the mark followed by the site title "codon", so the wordmark
stays readable in dark mode.
