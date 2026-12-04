<script setup lang="ts">
/**
 * Horizontal bar chart for blog posts, drawn with HTML so the labels stay readable on a phone.
 * Each row: label, value (sets the bar length against `max`), text (printed after the bar),
 * tip (hover text) and hl (an xcodon row, drawn in the accent colour).
 */
defineProps<{
  title: string
  sub?: string
  max: number
  rows: { label: string; value: number; text: string; tip?: string; hl?: boolean }[]
  colA?: string
  colB?: string
}>()
</script>

<template>
  <div class="xb-chart">
    <h3>{{ title }}</h3>
    <div v-if="sub" class="xb-sub">{{ sub }}</div>
    <div class="xb-bars" role="img" :aria-label="title">
      <div v-for="r in rows" :key="r.label" class="xb-row" :class="{ hl: r.hl }" :title="r.tip">
        <span class="xb-label">{{ r.label }}</span>
        <span class="xb-track">
          <span class="xb-bar" :style="{ width: `${Math.max((r.value / max) * 100, 0.5)}%` }">
            <span class="xb-val">{{ r.text }}</span>
          </span>
        </span>
      </div>
    </div>
    <details>
      <summary>Show data</summary>
      <table>
        <thead>
          <tr><th>{{ colA ?? 'Item' }}</th><th>{{ colB ?? 'Value' }}</th></tr>
        </thead>
        <tbody>
          <tr v-for="r in rows" :key="r.label"><td>{{ r.label }}</td><td>{{ r.text }}</td></tr>
        </tbody>
      </table>
    </details>
  </div>
</template>
