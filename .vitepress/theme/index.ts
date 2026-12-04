import DefaultTheme from 'vitepress/theme'
import '@fontsource-variable/montserrat'
import XHome from './XHome.vue'
import BarChart from './blog/BarChart.vue'
import DotPlot from './blog/DotPlot.vue'
import './custom.css'

export default {
  extends: DefaultTheme,
  enhanceApp({ app }) {
    app.component('XHome', XHome)
    app.component('BarChart', BarChart)
    app.component('DotPlot', DotPlot)
  },
}
