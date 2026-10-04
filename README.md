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

## Demo video

The home page plays `public/media/xcodon-demo.mp4` (with `xcodon-demo-poster.png`). Media files
are not kept in git, so the hero shows the headline alone until the video is present at build time
or served from elsewhere.
