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
      'Lightweight academic research agent: TUI, LiteLLM, MCP, Coala, checkpoint and harness.',
    base: '/',
    lang: 'en-US',
    srcExclude: ['README.md'],

    themeConfig: {
      nav: [
        { text: 'Home', link: '/' },
        { text: 'Guide', link: '/guide' },
        { text: 'Docs', link: '/docs' },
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
        message: 'xcodon documentation',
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
