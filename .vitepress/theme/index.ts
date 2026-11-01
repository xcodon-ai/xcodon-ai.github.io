import DefaultTheme from 'vitepress/theme'
import '@fontsource-variable/montserrat'
import XHome from './XHome.vue'
import './custom.css'

export default {
  extends: DefaultTheme,
  enhanceApp({ app }) {
    app.component('XHome', XHome)
  },
}
