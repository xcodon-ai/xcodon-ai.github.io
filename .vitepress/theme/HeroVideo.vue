<script setup lang="ts">
import { ref } from 'vue'
import { withBase } from 'vitepress'

// The demo video lives in docs/public/media/, which git ignores: a clone without the file
// shows the plain hero instead of an empty box.
const failed = ref(false)
</script>

<template>
  <div v-if="!failed" class="hero-video">
    <video
      :src="withBase('/media/xcodon-demo.mp4')"
      :poster="withBase('/media/xcodon-demo-poster.png')"
      autoplay
      muted
      loop
      playsinline
      preload="metadata"
      aria-label="xcodon demo: the terminal UI and the web workbench running an analysis"
      @error="failed = true"
    />
  </div>
</template>

<style scoped>
.hero-video {
  position: relative;
  width: 100%;
  border-radius: 12px;
  overflow: hidden;
  border: 1px solid var(--vp-c-divider);
  box-shadow: 0 18px 48px rgba(0, 0, 0, 0.35);
  background: #161616;
  aspect-ratio: 16 / 9;
}
.hero-video video {
  display: block;
  width: 100%;
  height: 100%;
  object-fit: cover;
}
</style>
