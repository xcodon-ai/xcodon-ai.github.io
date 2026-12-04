<script setup lang="ts">
/**
 * Published versus reproduced values, one row per metric: an open circle for the published value,
 * a filled dot for xcodon's, and an optional warm diamond for a value before a researcher's fix.
 */
const props = defineProps<{
  title: string
  sub?: string
  min: number
  max: number
  ticks: number[]
  groups: {
    name: string
    rows: { label: string; pub: number; rep: number; before?: number; beforeText?: string }[]
  }[]
}>()

const pos = (v: number) => `${((v - props.min) / (props.max - props.min)) * 100}%`
</script>

<template>
  <div class="xb-chart">
    <h3>{{ title }}</h3>
    <div v-if="sub" class="xb-sub">{{ sub }}</div>
    <div class="xb-legend">
      <span><i class="xb-dot pub" />Published</span>
      <span><i class="xb-dot rep" />Reproduced by xcodon</span>
      <span><i class="xb-dot before" />Before researcher revision</span>
    </div>
    <div class="xb-dots" role="img" :aria-label="title">
      <template v-for="g in groups" :key="g.name">
        <div class="xb-group">{{ g.name }}</div>
        <div
          v-for="r in g.rows"
          :key="r.label"
          class="xb-drow"
          :title="`${r.label}: published ${r.pub}, xcodon ${r.rep}${r.before ? `, before revision ${r.beforeText ?? r.before}` : ''}`"
        >
          <span class="xb-label">{{ r.label }}</span>
          <span class="xb-dtrack">
            <i v-for="t in ticks" :key="t" class="xb-tick" :style="{ left: pos(t) }" />
            <i v-if="r.before" class="xb-dot before" :style="{ left: pos(r.before) }" />
            <i class="xb-dot pub" :style="{ left: pos(r.pub) }" />
            <i class="xb-dot rep" :style="{ left: pos(r.rep) }" />
          </span>
        </div>
      </template>
      <div class="xb-drow xb-axis">
        <span class="xb-label" />
        <span class="xb-dtrack">
          <span v-for="t in ticks" :key="t" class="xb-ticklabel" :style="{ left: pos(t) }">
            {{ t.toFixed(1) }}
          </span>
        </span>
      </div>
    </div>
    <details>
      <summary>Show data</summary>
      <table>
        <thead>
          <tr><th>Metric</th><th>Published</th><th>xcodon</th><th>Before revision</th></tr>
        </thead>
        <tbody>
          <template v-for="g in groups" :key="g.name">
            <tr v-for="r in g.rows" :key="r.label">
              <td>{{ g.name }} · {{ r.label }}</td>
              <td>{{ r.pub }}</td>
              <td>{{ r.rep }}</td>
              <td>{{ r.beforeText ?? r.before ?? '—' }}</td>
            </tr>
          </template>
        </tbody>
      </table>
    </details>
  </div>
</template>
