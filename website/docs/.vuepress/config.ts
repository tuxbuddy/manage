import { viteBundler } from '@vuepress/bundler-vite'
import { defaultTheme } from '@vuepress/theme-default'
import { defineUserConfig } from 'vuepress'

export default defineUserConfig({
  // lightningcss（vite 默认压缩器）与 vuepress rc.33 主题 CSS 不兼容，关闭 CSS 压缩
  bundler: viteBundler({
    viteOptions: {
      build: { cssMinify: false },
    },
  }),

  lang: 'zh-CN',
  title: 'manage',
  description:
    'TuxBuddy manage 套件：控制面 manage-service、多发行版 manage-agent、控制台与私有软件仓库的部署与文档',
  base: '/manage/',
  head: [['link', { rel: 'icon', href: '/manage/logo.svg' }]],

  theme: defaultTheme({
    logo: '/logo.svg',
    repo: 'tuxbuddy/manage',
    navbar: [
      { text: '快速开始', link: '/guide/deploy-docker' },
      { text: 'Helm 部署', link: '/guide/deploy-k8s' },
      { text: '架构', link: '/guide/architecture' },
      { text: 'FAQ', link: '/guide/faq' },
      { text: 'GitHub', link: 'https://github.com/tuxbuddy/manage' },
    ],
    sidebar: {
      '/guide/': [
        {
          text: '部署',
          children: ['deploy-docker', 'deploy-k8s', 'deploy-systemd'],
        },
        {
          text: 'Agent',
          children: ['agent-install'],
        },
        {
          text: '架构与配置',
          children: ['architecture', 'config'],
        },
        {
          text: '迁移与兼容',
          children: ['migration', 'legacy-compat', 'faq'],
        },
      ],
    },
  }),
})
