import { defineConfig } from 'vitepress'
import { withSidebar } from 'vitepress-sidebar'

const vitePressOptions = {
  base: '/kona-cli-framework/',
  ignoreDeadLinks: true,
  title: "Kona",
  description: "CLI Framework for Luau Runtimes",
  themeConfig: {
    nav: [
      { text: 'Home', link: '/' },
      { text: 'Quick Start', link: '/guide/quick-start' },
      { text: 'API Reference', link: '/api-reference' }
    ],

    socialLinks: [
      { icon: 'github', link: 'https://github.com/0a-r4/kona-cli' }
    ]
  }
}

const vitePressSidebarOptions = {
  documentRootPath: '/docs',
  collapsed: false,
  capitalizeFirst: true,
  useTitleFromFileHeading: true,
  useFolderTitleFromIndexFile: true,
  useFolderLinkFromIndexFile: true,
  sortMenusByFrontmatterOrder: true,
  frontmatterOrderDefaultValue: 999,
  excludeFiles: ['index.md']
}

export default defineConfig(withSidebar(vitePressOptions, vitePressSidebarOptions))