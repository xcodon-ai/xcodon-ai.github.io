<script setup lang="ts">
import { onBeforeUnmount, onMounted, ref } from 'vue'
import { withBase } from 'vitepress'

const INSTALL = 'curl -fsSL https://xcodon.ai/install.sh | bash'
const START_WEB = 'xcodon onboard'
const START_TUI = 'xcodon init myproject && xcodon run myproject'

// The demo video lives in public/media/. If it fails to load, the poster image shows instead.
const videoFailed = ref(false)

// Which copy button last succeeded, so its label can read "Copied" for a moment.
const copied = ref('')
let copiedTimer: ReturnType<typeof setTimeout> | undefined

async function copy(key: string, text: string) {
  try {
    await navigator.clipboard.writeText(text)
  } catch {
    const area = document.createElement('textarea')
    area.value = text
    area.setAttribute('readonly', '')
    area.style.position = 'fixed'
    area.style.opacity = '0'
    document.body.appendChild(area)
    area.select()
    document.execCommand('copy')
    area.remove()
  }
  copied.value = key
  clearTimeout(copiedTimer)
  copiedTimer = setTimeout(() => (copied.value = ''), 1600)
}

// Sections fade in once as they scroll into view. Without IntersectionObserver, or with reduced
// motion, they are visible from the start (the CSS only hides them under .xh-anim).
const root = ref<HTMLElement | null>(null)
let observer: IntersectionObserver | undefined

onMounted(() => {
  const el = root.value
  if (!el) return
  const reduce = window.matchMedia('(prefers-reduced-motion: reduce)').matches
  if (reduce || !('IntersectionObserver' in window)) return
  el.classList.add('xh-anim')
  observer = new IntersectionObserver(
    (entries) => {
      for (const entry of entries) {
        if (entry.isIntersecting) {
          entry.target.classList.add('is-in')
          observer?.unobserve(entry.target)
        }
      }
    },
    { rootMargin: '0px 0px -8% 0px', threshold: 0.12 },
  )
  el.querySelectorAll('.xh-reveal').forEach((node) => observer!.observe(node))
})

onBeforeUnmount(() => {
  observer?.disconnect()
  clearTimeout(copiedTimer)
})

const smallFeatures = [
  {
    icon: 'skills',
    title: 'Community skills',
    text: 'Planning names the methods your aim needs, finds matching skills on skills.sh, checks each one against your plan, and installs the good ones.',
  },
  {
    icon: 'memory',
    title: 'Learns from each run',
    text: 'Project and host memory, your own domain notes, and a reflection pass that turns repeated fixes into skills the next run inherits.',
  },
  {
    icon: 'app',
    title: 'Standalone apps',
    text: 'Package a validated pipeline as a small app with typed inputs and outputs. Run it from a browser form or the command line.',
  },
  {
    icon: 'screen',
    title: 'Terminal or browser',
    text: 'A full-screen terminal UI, or a local web workbench with the chat beside your project files and an editor.',
  },
  {
    icon: 'bolt',
    title: 'Headless runs',
    text: 'One command runs a project unattended. Super mode paces itself through the checklist and resumes after a crash.',
  },
  {
    icon: 'server',
    title: 'Runs where you work',
    text: 'Linux, macOS, high-performance computing clusters, and Windows inside WSL2. No root access needed.',
  },
]
</script>

<template>
  <div ref="root" class="xh">
    <!-- Hero -->
    <section class="xh-hero">
      <div class="xh-glow" aria-hidden="true" />
      <div class="xh-wrap xh-hero-inner">
        <p class="xh-eyebrow xh-reveal">
          <span class="xh-eyebrow-dot" aria-hidden="true" />
          Research execution layer
        </p>
        <h1 class="xh-title xh-reveal">
          <span class="xh-title-1">
            <img
              class="xh-title-mark"
              :src="withBase('/brand/xcodon-mark.png')"
              alt="x"
              width="757"
              height="710"
            />codon
          </span>
          <span class="xh-title-2">Research that actually runs.</span>
        </h1>
        <p class="xh-lead xh-reveal">
          A model-agnostic research execution layer for AI-enabled science.
        </p>
        <p class="xh-sub xh-reveal">
          Turn a paper or a research plan into an analysis that runs. Use any model, including
          local ones. Tools run in containers on your own machine. Every step is checked and kept
          on the record, so others can reproduce the result.
        </p>
        <div class="xh-actions xh-reveal">
          <a class="xh-btn xh-btn-primary" :href="withBase('/guide')">Get started</a>
          <a class="xh-btn" :href="withBase('/docs')">Documentation</a>
          <a class="xh-btn" href="https://github.com/xcodon-ai/xcodon" target="_blank" rel="noopener">
            <svg viewBox="0 0 24 24" width="16" height="16" aria-hidden="true">
              <path
                fill="currentColor"
                d="M12 .5a11.5 11.5 0 0 0-3.64 22.41c.58.1.79-.25.79-.56v-2c-3.2.7-3.88-1.37-3.88-1.37-.53-1.33-1.28-1.69-1.28-1.69-1.05-.71.08-.7.08-.7 1.16.08 1.77 1.19 1.77 1.19 1.03 1.77 2.7 1.26 3.36.96.1-.75.4-1.26.73-1.55-2.55-.29-5.24-1.28-5.24-5.68 0-1.26.45-2.28 1.19-3.09-.12-.29-.52-1.46.11-3.05 0 0 .97-.31 3.17 1.18a11 11 0 0 1 5.77 0c2.2-1.49 3.17-1.18 3.17-1.18.63 1.59.23 2.76.11 3.05.74.81 1.19 1.83 1.19 3.09 0 4.41-2.69 5.38-5.25 5.67.41.36.78 1.06.78 2.14v3.17c0 .31.21.67.8.56A11.5 11.5 0 0 0 12 .5Z"
              />
            </svg>
            GitHub
          </a>
        </div>
        <div class="xh-install xh-reveal">
          <code><span class="xh-prompt" aria-hidden="true">$</span>{{ INSTALL }}</code>
          <button type="button" class="xh-copy" @click="copy('hero', INSTALL)">
            {{ copied === 'hero' ? 'Copied' : 'Copy' }}
          </button>
        </div>
      </div>

      <!-- Product window -->
      <div class="xh-wrap xh-reveal">
        <div class="xh-window">
          <div class="xh-window-body">
            <video
              v-if="!videoFailed"
              :src="withBase('/media/xcodon-demo.mp4')"
              :poster="withBase('/media/xcodon-demo-poster.png')"
              autoplay
              muted
              loop
              playsinline
              preload="metadata"
              aria-label="xcodon demo: the terminal UI and the web workbench running an analysis"
              @error="videoFailed = true"
            />
            <img
              v-else
              :src="withBase('/media/xcodon-demo-poster.png')"
              alt="The xcodon workbench running an analysis"
            />
          </div>
        </div>
      </div>
    </section>

    <!-- Core features -->
    <section class="xh-section">
      <div class="xh-wrap">
        <header class="xh-head xh-reveal">
          <p class="xh-kicker">How it works</p>
          <h2>Plan it. Run it.<br />Keep it on the record.</h2>
          <p>
            Each project is a folder with a plan, your inputs, the agent's workspace and its
            outputs. The agent reads the paper, plans, runs analyses through reproducible tools,
            and writes down what it did so you can check it.
          </p>
        </header>

        <div class="xh-bento">
          <!-- Plan -->
          <article class="xh-card xh-reveal">
            <div class="xh-card-text">
              <h3>Plan, then work the checklist</h3>
              <p>
                From a PDF, a URL or your own plan, xcodon writes a research plan with a
                step-by-step checklist. You review it first. Then it works through the steps and
                asks before it runs anything.
              </p>
            </div>
            <div class="xh-shot" aria-hidden="true">
              <div class="xh-shot-file">outputs/research_plan.md</div>
              <ul class="xh-check">
                <li class="done"><i />Get the dataset and check its metadata</li>
                <li class="done"><i />Quality control and normalization</li>
                <li class="run"><i />Differential expression<em>running</em></li>
                <li><i />Pathway enrichment</li>
                <li><i />Figures and report</li>
              </ul>
              <div class="xh-ask">
                <span>Run <code>Rscript workspace/de.R</code>?</span>
                <span class="xh-ask-btns"><b>Approve</b><span>Deny</span></span>
              </div>
            </div>
          </article>

          <!-- Containers -->
          <article class="xh-card xh-reveal">
            <div class="xh-card-text">
              <h3>Real tools, in containers</h3>
              <p>
                Thousands of bioinformatics command-line tools and workflows through Coala MCP
                toolsets, plus Python and R in containers on your machine. Real runs, not
                simulations.
              </p>
              <a class="xh-link" href="https://coala.info/mp/" target="_blank" rel="noopener">
                Browse Coala tools and skills →
              </a>
            </div>
            <div class="xh-shot xh-term" aria-hidden="true">
              <div class="xh-term-line"><span class="k">library</span><span class="v">coala search deseq2</span></div>
              <div class="xh-term-line"><span class="k">skill</span><span class="v">coala skill <span class="nb">bioconductor-deseq2</span></span></div>
              <div class="xh-term-line"><span class="k">run</span><span class="v">Rscript workspace/de.R</span></div>
              <div class="xh-term-line"><span class="k">tool</span><span class="v">coala search fastqc</span></div>
              <div class="xh-term-line"><span class="k">mcp</span><span class="v">coala mcp fastqc</span></div>              <div class="xh-engines">
                <span>Docker</span><span>Podman</span><span>Apptainer</span><span>Singularity</span><span>xcrunner</span>
              </div>
            </div>
          </article>

          <!-- Validation -->
          <article class="xh-card xh-reveal">
            <div class="xh-card-text">
              <h3>Every step is checked</h3>
              <p>
                A fixed gate checks each finished step. A model judge grades the analysis. At the
                end, a referee adds steps for anything missing.
              </p>
            </div>
            <div class="xh-shot" aria-hidden="true">
              <ol class="xh-pipe">
                <li>
                  <span class="xh-pipe-n">1</span>
                  <span class="xh-pipe-t"><b>Gate</b>Files exist, tools ran, sources used</span>
                  <span class="xh-pill ok">pass</span>
                </li>
                <li>
                  <span class="xh-pipe-n">2</span>
                  <span class="xh-pipe-t"><b>Judge</b>Does the result answer the step?</span>
                  <span class="xh-pill ok">pass</span>
                </li>
                <li>
                  <span class="xh-pipe-n">3</span>
                  <span class="xh-pipe-t"><b>Referee</b>Is any deliverable missing?</span>
                  <span class="xh-pill">+1 step</span>
                </li>
              </ol>
            </div>
          </article>

          <!-- Record -->
          <article class="xh-card xh-reveal">
            <div class="xh-card-text">
              <h3>Everything on the record</h3>
              <p>
                An append-only notebook logs every action. A readable report is built from it.
                Anyone can follow what was run, in what order, and why.
              </p>
            </div>
            <div class="xh-shot xh-note" aria-hidden="true">
              <div class="xh-shot-file">outputs/myproject_notebook.md</div>
              <div class="xh-note-h">## Step 3 · Differential expression</div>
              <div class="xh-note-l"><span>14:02</span>read inputs/counts.tsv</div>
              <div class="xh-note-l"><span>14:03</span>run Rscript workspace/de.R → exit 0</div>
              <div class="xh-note-l"><span>14:07</span>write outputs/de_results.csv</div>
              <div class="xh-note-l"><span>14:07</span>gate pass · judge pass</div>
            </div>
          </article>

          <!-- Models -->
          <article class="xh-card xh-card-wide xh-reveal">
            <div class="xh-card-text">
              <h3>Use any model, including local ones</h3>
              <p>
                xcodon reaches models through LiteLLM. Use a hosted provider, a ChatGPT
                subscription, a gateway, or a server on your own hardware. Change the model with
                one line in <code>agent.yaml</code>.
              </p>
              <a class="xh-link" :href="withBase('/llm-configuration')">Set up a model →</a>
            </div>
            <div class="xh-models" aria-label="Supported model providers">
              <span>gemini/</span>
              <span>anthropic/</span>
              <span>openai/</span>
              <span>chatgpt/</span>
              <span>openrouter/</span>
              <span>azure/</span>
              <span>bedrock/</span>
              <span>vertex_ai/</span>
              <span>litellm_proxy/</span>
              <span class="local">ollama_chat/</span>
              <span class="local">hosted_vllm/</span>
              <span class="local">lm_studio/</span>
            </div>
          </article>
        </div>

        <div class="xh-grid">
          <article v-for="f in smallFeatures" :key="f.title" class="xh-mini xh-reveal">
            <span class="xh-icon" aria-hidden="true">
              <svg v-if="f.icon === 'skills'" viewBox="0 0 24 24"><path d="M12 2 3 7l9 5 9-5-9-5Z" /><path d="m3 12 9 5 9-5" /><path d="m3 17 9 5 9-5" /></svg>
              <svg v-else-if="f.icon === 'memory'" viewBox="0 0 24 24"><path d="M3 12a9 9 0 1 0 3-6.7" /><path d="M3 4v5h5" /><path d="M12 7v5l3 2" /></svg>
              <svg v-else-if="f.icon === 'app'" viewBox="0 0 24 24"><path d="m21 8-9-5-9 5v8l9 5 9-5V8Z" /><path d="m3 8 9 5 9-5" /><path d="M12 13v8" /></svg>
              <svg v-else-if="f.icon === 'screen'" viewBox="0 0 24 24"><rect x="3" y="4" width="18" height="13" rx="2" /><path d="m7 9 3 2-3 2" /><path d="M12 13h4" /><path d="M8 21h8" /></svg>
              <svg v-else-if="f.icon === 'bolt'" viewBox="0 0 24 24"><path d="M13 2 4 14h7l-1 8 9-12h-7l1-8Z" /></svg>
              <svg v-else viewBox="0 0 24 24"><rect x="3" y="3" width="18" height="7" rx="2" /><rect x="3" y="14" width="18" height="7" rx="2" /><path d="M7 6.5h.01M7 17.5h.01" /></svg>
            </span>
            <h3>{{ f.title }}</h3>
            <p>{{ f.text }}</p>
          </article>
        </div>
      </div>
    </section>

    <!-- Install -->
    <section class="xh-section xh-section-tight">
      <div class="xh-wrap">
        <header class="xh-head xh-reveal">
          <p class="xh-kicker">Get going</p>
          <h2>Start with one command</h2>
        </header>
        <div class="xh-start">
          <article class="xh-card xh-reveal">
            <div class="xh-card-text">
              <h3>Install</h3>
              <p>
                The installer needs no root access and brings its own Python. It also reports
                which container engine works on this machine.
              </p>
            </div>
            <div class="xh-cmd">
              <code><span class="xh-prompt" aria-hidden="true">$</span>{{ INSTALL }}</code>
              <button type="button" class="xh-copy" @click="copy('install', INSTALL)">
                {{ copied === 'install' ? 'Copied' : 'Copy' }}
              </button>
            </div>
          </article>
          <article class="xh-card xh-reveal">
            <div class="xh-card-text">
              <h3>Start a project</h3>
              <p>Open the web workbench in your browser, or create a project and use the terminal UI.</p>
            </div>
            <div class="xh-cmd">
              <code><span class="xh-prompt" aria-hidden="true">$</span>{{ START_WEB }}</code>
              <button type="button" class="xh-copy" @click="copy('web', START_WEB)">
                {{ copied === 'web' ? 'Copied' : 'Copy' }}
              </button>
            </div>
            <div class="xh-cmd">
              <code><span class="xh-prompt" aria-hidden="true">$</span>{{ START_TUI }}</code>
              <button type="button" class="xh-copy" @click="copy('tui', START_TUI)">
                {{ copied === 'tui' ? 'Copied' : 'Copy' }}
              </button>
            </div>
          </article>
        </div>
        <p class="xh-note-small xh-reveal">
          Installing on a cluster, from a wheel, or from a checkout? The
          <a :href="withBase('/guide#install')">Guide</a> lists every option.
        </p>
      </div>
    </section>

    <!-- Closing call to action -->
    <section class="xh-cta">
      <div class="xh-glow xh-glow-cta" aria-hidden="true" />
      <div class="xh-wrap xh-reveal">
        <img
          class="xh-cta-mark"
          :src="withBase('/brand/xcodon-mark.png')"
          alt=""
          width="757"
          height="710"
        />
        <h2>Make your next analysis reproducible</h2>
        <p>
          Give xcodon a paper or a plan. Review the checklist. Let it run, and keep the full
          record of what it did.
        </p>
        <div class="xh-actions">
          <a class="xh-btn xh-btn-primary" :href="withBase('/guide')">Read the guide</a>
          <a class="xh-btn" :href="withBase('/docs')">Documentation</a>
          <a class="xh-btn" :href="withBase('/llm-configuration')">Model setup</a>
          <a class="xh-btn" href="https://github.com/xcodon-ai/xcodon" target="_blank" rel="noopener">GitHub</a>
        </div>
      </div>
    </section>
  </div>
</template>

<style scoped>
.xh {
  --xh-max: 1152px;
  --xh-radius: 18px;
  overflow-x: clip;
  color: var(--vp-c-text-1);
}
.xh-wrap {
  position: relative;
  max-width: var(--xh-max);
  margin: 0 auto;
  padding: 0 24px;
}
@media (max-width: 640px) {
  .xh-wrap {
    padding: 0 16px;
  }
}

/* Reveal on scroll. Only active when the script adds .xh-anim. */
.xh.xh-anim .xh-reveal {
  opacity: 0;
  transform: translateY(18px);
  transition:
    opacity 0.7s ease,
    transform 0.7s cubic-bezier(0.2, 0.7, 0.2, 1);
}
.xh.xh-anim .xh-reveal.is-in {
  opacity: 1;
  transform: none;
}

/* ---------- Hero ---------- */
.xh-hero {
  position: relative;
  margin-top: calc(-1 * var(--vp-nav-height));
  padding: calc(var(--vp-nav-height) + 72px) 0 40px;
}
.xh-glow {
  position: absolute;
  inset: 0 0 auto 0;
  height: 900px;
  pointer-events: none;
  background:
    radial-gradient(48% 42% at 50% 0%, var(--xh-glow-1), transparent 72%),
    radial-gradient(30% 30% at 78% 22%, var(--xh-glow-2), transparent 70%),
    radial-gradient(28% 28% at 22% 30%, var(--xh-glow-3), transparent 70%);
}
.xh-glow::after {
  content: '';
  position: absolute;
  inset: 0;
  background-image: radial-gradient(var(--xh-dot) 1px, transparent 1px);
  background-size: 22px 22px;
  mask-image: radial-gradient(60% 55% at 50% 20%, #000 20%, transparent 75%);
  -webkit-mask-image: radial-gradient(60% 55% at 50% 20%, #000 20%, transparent 75%);
}
.xh-hero-inner {
  text-align: center;
  display: flex;
  flex-direction: column;
  align-items: center;
}
.xh-eyebrow {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  margin: 0 0 22px;
  padding: 5px 12px;
  border: 1px solid var(--xh-border);
  border-radius: 999px;
  background: var(--xh-chip);
  font-size: 12px;
  font-weight: 500;
  letter-spacing: 0.14em;
  text-transform: uppercase;
  color: var(--vp-c-text-2);
}
.xh-eyebrow-dot {
  width: 6px;
  height: 6px;
  border-radius: 50%;
  background: var(--xh-cyan);
  box-shadow: 0 0 10px var(--xh-cyan);
}
.xh-title {
  margin: 0;
  font-family: var(--xh-display);
  font-weight: 600;
  letter-spacing: -0.02em;
  line-height: 1.1;
}
.xh-title-1 {
  display: inline-flex;
  align-items: center;
  font-size: clamp(48px, 8vw, 84px);
  color: var(--xh-word);
}
.xh-title-mark {
  height: 0.98em;
  width: auto;
  margin-right: 0.02em;
  transform: translateY(0.04em);
}
.xh-title-2 {
  display: block;
  margin-top: 10px;
  font-size: clamp(28px, 4.6vw, 52px);
  background: linear-gradient(90deg, var(--xh-grad-a), var(--xh-grad-b));
  -webkit-background-clip: text;
  background-clip: text;
  color: transparent;
  padding-bottom: 0.08em;
}
.xh-lead {
  margin: 26px 0 0;
  font-size: 18px;
  font-weight: 500;
  color: var(--vp-c-text-1);
}
.xh-sub {
  max-width: 680px;
  margin: 12px 0 0;
  font-size: 16px;
  line-height: 1.7;
  color: var(--vp-c-text-2);
}
.xh-actions {
  display: flex;
  flex-wrap: wrap;
  justify-content: center;
  gap: 12px;
  margin-top: 32px;
}
.xh-btn {
  display: inline-flex;
  align-items: center;
  gap: 8px;
  height: 42px;
  padding: 0 20px;
  border-radius: 999px;
  border: 1px solid var(--xh-border-strong);
  background: var(--xh-chip);
  color: var(--vp-c-text-1);
  font-size: 14px;
  font-weight: 600;
  text-decoration: none;
  transition:
    background 0.2s,
    border-color 0.2s,
    transform 0.2s;
}
.xh-btn:hover {
  border-color: var(--xh-accent);
  transform: translateY(-1px);
}
.xh-btn-primary {
  border-color: transparent;
  background: var(--xh-btn-bg);
  color: var(--xh-btn-text);
}
.xh-btn-primary:hover {
  border-color: transparent;
  background: var(--xh-btn-bg-hover);
}
.xh-install {
  display: flex;
  align-items: center;
  gap: 12px;
  max-width: 100%;
  margin-top: 22px;
  padding: 8px 8px 8px 16px;
  border: 1px solid var(--xh-border);
  border-radius: 12px;
  background: var(--xh-screen);
}
.xh-install code,
.xh-cmd code {
  overflow-x: auto;
  white-space: nowrap;
  font-family: var(--vp-font-family-mono);
  font-size: 13.5px;
  color: var(--vp-c-text-1);
  scrollbar-width: none;
}
.xh-prompt {
  margin-right: 10px;
  color: var(--xh-accent);
  user-select: none;
}
.xh-copy {
  flex: none;
  height: 30px;
  padding: 0 12px;
  border: 1px solid var(--xh-border);
  border-radius: 8px;
  font-size: 12px;
  font-weight: 500;
  color: var(--vp-c-text-2);
  transition:
    color 0.2s,
    border-color 0.2s;
}
.xh-copy:hover {
  color: var(--vp-c-text-1);
  border-color: var(--xh-accent);
}

/* Product window */
.xh-window {
  margin: 64px auto 0;
  max-width: 1040px;
  border: 1px solid var(--xh-border-strong);
  border-radius: 16px;
  overflow: hidden;
  background: var(--xh-screen);
  box-shadow:
    0 40px 100px -30px var(--xh-shadow),
    0 0 0 1px var(--xh-ring) inset;
}
.xh-window-body {
  aspect-ratio: 16 / 9;
  background: #0d1117;
}
.xh-window-body video,
.xh-window-body img {
  display: block;
  width: 100%;
  height: 100%;
  object-fit: cover;
}

/* ---------- Sections ---------- */
.xh-section {
  padding: 112px 0 0;
}
.xh-section-tight {
  padding-top: 104px;
}
.xh-head {
  max-width: 720px;
  margin: 0 auto 48px;
  text-align: center;
}
.xh-kicker {
  margin: 0 0 12px;
  font-size: 13px;
  font-weight: 600;
  letter-spacing: 0.14em;
  text-transform: uppercase;
  color: var(--xh-accent);
}
.xh-head h2,
.xh-cta h2 {
  margin: 0;
  font-family: var(--xh-display);
  font-size: clamp(30px, 4vw, 44px);
  font-weight: 600;
  line-height: 1.15;
  letter-spacing: -0.02em;
}
.xh-head p:not(.xh-kicker) {
  margin: 18px 0 0;
  font-size: 16px;
  line-height: 1.7;
  color: var(--vp-c-text-2);
}

/* Bento cards */
.xh-bento {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 20px;
}
@media (max-width: 860px) {
  .xh-bento {
    grid-template-columns: minmax(0, 1fr);
  }
}
.xh-bento > .xh-card:not(.xh-card-wide) {
  gap: 16px;
}
.xh-card {
  display: flex;
  flex-direction: column;
  gap: 24px;
  padding: 28px;
  border: 1px solid var(--xh-border);
  border-radius: var(--xh-radius);
  background: var(--xh-card);
  transition: border-color 0.25s;
}
.xh-card:hover {
  border-color: var(--xh-border-strong);
}
@media (max-width: 640px) {
  .xh-card {
    padding: 20px;
  }
}
.xh-card h3,
.xh-mini h3 {
  margin: 0;
  font-size: 19px;
  font-weight: 600;
  letter-spacing: -0.01em;
}
.xh-card-text p,
.xh-mini p {
  margin: 10px 0 0;
  font-size: 14.5px;
  line-height: 1.65;
  color: var(--vp-c-text-2);
}
.xh-card-text code {
  font-family: var(--vp-font-family-mono);
  font-size: 0.9em;
  padding: 1px 6px;
  border-radius: 5px;
  background: var(--xh-chip-strong);
}
.xh-link {
  display: inline-block;
  margin-top: 6px;
  font-size: 14px;
  font-weight: 600;
  color: var(--xh-accent);
  text-decoration: none;
}
.xh-link:hover {
  text-decoration: underline;
}
.xh-card-wide {
  grid-column: 1 / -1;
  display: grid;
  grid-template-columns: minmax(0, 0.9fr) minmax(0, 1.1fr);
  align-items: center;
  gap: 32px;
}
@media (max-width: 860px) {
  .xh-card-wide {
    grid-template-columns: minmax(0, 1fr);
  }
}

/* Small "screenshots" inside cards */
/* The panel starts right under the text and stretches to the bottom of the card, so the panels
   of cards side by side end level. */
.xh-shot {
  flex: 1;
  padding: 16px;
  border: 1px solid var(--xh-border);
  border-radius: 12px;
  background: var(--xh-screen);
  font-size: 13px;
}
.xh-shot-file {
  margin-bottom: 12px;
  font-family: var(--vp-font-family-mono);
  font-size: 11.5px;
  color: var(--vp-c-text-3);
}
.xh-check {
  margin: 0;
  padding: 0;
  list-style: none;
  counter-reset: step;
}
.xh-check li {
  counter-increment: step;
  display: flex;
  align-items: center;
  gap: 10px;
  padding: 7px 0;
  color: var(--vp-c-text-2);
}
.xh-check li::before {
  content: counter(step) '.';
  width: 16px;
  font-family: var(--vp-font-family-mono);
  font-size: 12px;
  color: var(--vp-c-text-3);
}
.xh-check i {
  flex: none;
  width: 16px;
  height: 16px;
  border: 1.5px solid var(--xh-border-strong);
  border-radius: 5px;
}
.xh-check li.done {
  color: var(--vp-c-text-3);
}
.xh-check li.done i {
  border-color: transparent;
  background:
    url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 16 16'%3E%3Cpath d='m4 8.5 2.5 2.5L12 5.5' fill='none' stroke='white' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'/%3E%3C/svg%3E")
      center / 100% no-repeat,
    var(--xh-blue);
}
.xh-check li.run {
  color: var(--vp-c-text-1);
  font-weight: 500;
}
.xh-check li.run i {
  border-color: var(--xh-cyan);
  border-radius: 50%;
  border-top-color: transparent;
  animation: xh-spin 1.1s linear infinite;
}
.xh-check em {
  margin-left: auto;
  font-style: normal;
  font-size: 11.5px;
  color: var(--xh-accent);
}
@keyframes xh-spin {
  to {
    transform: rotate(360deg);
  }
}
.xh-ask {
  display: flex;
  flex-wrap: wrap;
  align-items: center;
  justify-content: space-between;
  gap: 10px;
  margin-top: 12px;
  padding: 10px 12px;
  border: 1px solid var(--xh-border);
  border-radius: 10px;
  background: var(--xh-card);
  color: var(--vp-c-text-2);
}
.xh-ask code {
  font-family: var(--vp-font-family-mono);
  font-size: 12px;
  color: var(--vp-c-text-1);
}
.xh-ask-btns {
  display: flex;
  gap: 6px;
  font-size: 12px;
}
.xh-ask-btns > * {
  padding: 3px 10px;
  border-radius: 6px;
  border: 1px solid var(--xh-border);
}
.xh-ask-btns b {
  border-color: transparent;
  background: var(--xh-btn-bg);
  color: var(--xh-btn-text);
}

.xh-term {
  font-family: var(--vp-font-family-mono);
  font-size: 12.5px;
}
.xh-term-line {
  display: flex;
  align-items: baseline;
  gap: 12px;
  padding: 8px 0;
  border-bottom: 1px dashed var(--xh-border);
  color: var(--vp-c-text-1);
}
.xh-term-line .k {
  flex: none;
  width: 60px;
  color: var(--vp-c-text-3);
}
/* A long command wraps inside the panel instead of being cut off. */
.xh-term-line .v {
  min-width: 0;
  overflow-wrap: anywhere;
}
.xh-term-line .nb {
  white-space: nowrap;
}
.xh-engines {
  display: flex;
  flex-wrap: wrap;
  gap: 6px;
  margin-top: 14px;
  font-family: var(--vp-font-family-base);
}
.xh-engines span {
  padding: 3px 9px;
  border-radius: 999px;
  background: var(--xh-chip-strong);
  font-size: 11.5px;
  color: var(--vp-c-text-2);
}

.xh-pipe {
  margin: 0;
  padding: 0;
  list-style: none;
  position: relative;
}
.xh-pipe li {
  position: relative;
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 10px 0;
}
.xh-pipe li + li::before {
  content: '';
  position: absolute;
  left: 13px;
  top: -12px;
  height: 22px;
  border-left: 1.5px dashed var(--xh-border-strong);
}
.xh-pipe-n {
  flex: none;
  display: grid;
  place-items: center;
  width: 28px;
  height: 28px;
  border-radius: 50%;
  background: linear-gradient(135deg, var(--xh-blue), var(--xh-cyan));
  color: #fff;
  font-size: 12px;
  font-weight: 700;
}
.xh-pipe-t {
  display: flex;
  flex-direction: column;
  min-width: 0;
  color: var(--vp-c-text-2);
  font-size: 12.5px;
}
.xh-pipe-t b {
  color: var(--vp-c-text-1);
  font-size: 13.5px;
}
.xh-pill {
  flex: none;
  margin-left: auto;
  padding: 2px 9px;
  border-radius: 999px;
  border: 1px solid var(--xh-border-strong);
  font-size: 11.5px;
  font-weight: 600;
  color: var(--vp-c-text-2);
}
.xh-pill.ok {
  border-color: transparent;
  background: var(--xh-ok-soft);
  color: var(--xh-ok);
}

.xh-note-h {
  margin-bottom: 6px;
  font-family: var(--vp-font-family-mono);
  font-size: 12.5px;
  font-weight: 600;
  color: var(--xh-accent);
}
.xh-note-l {
  display: flex;
  gap: 12px;
  padding: 5px 0;
  font-family: var(--vp-font-family-mono);
  font-size: 12.5px;
  color: var(--vp-c-text-1);
  white-space: nowrap;
  overflow: hidden;
  text-overflow: ellipsis;
}
.xh-note-l span {
  color: var(--vp-c-text-3);
}

.xh-models {
  display: flex;
  flex-wrap: wrap;
  gap: 8px;
}
.xh-models span {
  padding: 7px 12px;
  border: 1px solid var(--xh-border);
  border-radius: 10px;
  background: var(--xh-screen);
  font-family: var(--vp-font-family-mono);
  font-size: 12.5px;
  color: var(--vp-c-text-1);
}
.xh-models span.local {
  border-color: var(--xh-accent-border);
  color: var(--xh-accent);
}

/* Small feature grid */
.xh-grid {
  display: grid;
  grid-template-columns: repeat(3, minmax(0, 1fr));
  gap: 20px;
  margin-top: 20px;
}
@media (max-width: 960px) {
  .xh-grid {
    grid-template-columns: repeat(2, minmax(0, 1fr));
  }
}
@media (max-width: 600px) {
  .xh-grid {
    grid-template-columns: minmax(0, 1fr);
  }
}
.xh-mini {
  padding: 24px;
  border: 1px solid var(--xh-border);
  border-radius: var(--xh-radius);
  background: var(--xh-card);
}
.xh-mini h3 {
  font-size: 16.5px;
}
.xh-icon {
  display: grid;
  place-items: center;
  width: 38px;
  height: 38px;
  margin-bottom: 16px;
  border-radius: 10px;
  background: var(--xh-icon-bg);
  color: var(--xh-accent);
}
.xh-icon svg {
  width: 20px;
  height: 20px;
  fill: none;
  stroke: currentColor;
  stroke-width: 1.8;
  stroke-linecap: round;
  stroke-linejoin: round;
}

/* Install cards */
.xh-start {
  display: grid;
  grid-template-columns: repeat(2, minmax(0, 1fr));
  gap: 20px;
}
@media (max-width: 860px) {
  .xh-start {
    grid-template-columns: minmax(0, 1fr);
  }
}
.xh-start .xh-card {
  gap: 16px;
}
.xh-cmd {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 8px 8px 8px 14px;
  border: 1px solid var(--xh-border);
  border-radius: 10px;
  background: var(--xh-screen);
}
.xh-start .xh-card-text {
  margin-bottom: auto;
}
.xh-install code,
.xh-cmd code {
  flex: 1;
  min-width: 0;
}
.xh-note-small {
  margin: 24px 0 0;
  text-align: center;
  font-size: 14px;
  color: var(--vp-c-text-2);
}
.xh-note-small a {
  color: var(--xh-accent);
  font-weight: 500;
}

/* ---------- Closing call to action ---------- */
.xh-cta {
  position: relative;
  margin-top: 128px;
  padding: 112px 0 96px;
  text-align: center;
}
.xh-glow-cta {
  inset: 0;
  height: auto;
  background:
    radial-gradient(45% 60% at 50% 100%, var(--xh-glow-1), transparent 72%),
    radial-gradient(25% 40% at 30% 90%, var(--xh-glow-3), transparent 70%),
    radial-gradient(25% 40% at 70% 90%, var(--xh-glow-2), transparent 70%);
}
.xh-glow-cta::after {
  mask-image: radial-gradient(60% 70% at 50% 80%, #000 20%, transparent 75%);
  -webkit-mask-image: radial-gradient(60% 70% at 50% 80%, #000 20%, transparent 75%);
}
.xh-cta-mark {
  width: 64px;
  height: auto;
  margin: 0 auto 28px;
}
.xh-cta p {
  max-width: 600px;
  margin: 18px auto 0;
  font-size: 16px;
  line-height: 1.7;
  color: var(--vp-c-text-2);
}

@media (prefers-reduced-motion: reduce) {
  .xh-check li.run i {
    animation: none;
  }
  .xh-btn:hover {
    transform: none;
  }
}
</style>
