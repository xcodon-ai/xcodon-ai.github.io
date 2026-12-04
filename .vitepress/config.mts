import { defineConfig } from 'vitepress'
import { withMermaid } from 'vitepress-plugin-mermaid'

/**
 * Organization site: https://xcodon-ai.github.io/ serves this repository at the root, so base
 * stays '/'. The pages are the Markdown files at the repository root; README.md is the repo's
 * own notes, not a page.
 */
export default withMermaid(
  defineConfig({
    title: 'xcodon',
    description:
      'A model-agnostic research execution layer for AI-enabled science. Turn a paper or a ' +
      'research plan into an analysis that runs, checked and kept on the record.',
    base: '/',
    lang: 'en-US',
    srcExclude: ['README.md'],
    appearance: 'dark',

    head: [
      ['link', { rel: 'icon', type: 'image/png', sizes: '32x32', href: '/brand/favicon-32.png' }],
      ['link', { rel: 'icon', type: 'image/png', sizes: '64x64', href: '/brand/favicon-64.png' }],
      ['link', { rel: 'apple-touch-icon', href: '/brand/apple-touch-icon.png' }],
      ['meta', { name: 'theme-color', content: '#0a0d13' }],
      ['meta', { property: 'og:type', content: 'website' }],
      ['meta', { property: 'og:site_name', content: 'xcodon' }],
      ['meta', { property: 'og:title', content: 'xcodon — research that actually runs' }],
      [
        'meta',
        {
          property: 'og:description',
          content:
            'Turn a paper or a research plan into an analysis that runs. Any model, tools in ' +
            'containers, every step checked and kept on the record.',
        },
      ],
      ['meta', { property: 'og:image', content: 'https://xcodon-ai.github.io/brand/og-image.png' }],
      ['meta', { name: 'twitter:card', content: 'summary_large_image' }],
    ],

    themeConfig: {
      // The mark is the "x" of the wordmark; the site title supplies "codon".
      logo: { src: '/brand/xcodon-mark.png', alt: 'x' },
      siteTitle: 'codon',

      nav: [
        { text: 'Home', link: '/' },
        { text: 'Guide', link: '/guide' },
        { text: 'Docs', link: '/docs' },
        { text: 'Blog', link: '/blog/', activeMatch: '^/blog/' },
        { text: 'GitHub', link: 'https://github.com/xcodon-ai/xcodon' },
      ],

      sidebar: [
        {
          text: 'Guide',
          items: [{ text: 'Getting started', link: '/guide' }],
        },
        {
          text: 'Docs',
          items: [
            { text: 'Overview', link: '/docs' },
            { text: 'Agent & tools', link: '/agent' },
            { text: 'Configuration', link: '/configuration' },
            { text: 'LLM configuration', link: '/llm-configuration' },
            { text: 'Windows (WSL2)', link: '/windows-wsl' },
            { text: 'Config field reference', link: '/config-reference' },
            { text: 'Agent backend', link: '/agent-backends' },
            { text: 'Development', link: 'https://github.com/xcodon-ai/xcodon/blob/main/docs/development.md' },
          ],
        },
      ],

      socialLinks: [
        { icon: 'github', link: 'https://github.com/xcodon-ai/xcodon' },
      ],

      search: {
        provider: 'local',
      },

      footer: {
        message: 'Released under the PolyForm Noncommercial License 1.0.0.',
        copyright: 'Copyright © xcodon-ai',
      },

      editLink: {
        pattern:
          'https://github.com/xcodon-ai/xcodon-ai.github.io/edit/main/:path',
        text: 'Edit this page on GitHub',
      },
    },

    markdown: {
      lineNumbers: true,
    },

    mermaid: {},
  }),
)
