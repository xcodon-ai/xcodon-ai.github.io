---
title: 'Teaching Inkling-2-Mini to Think Concisely in xcodon: 52% Fewer Reasoning Tokens and 4.2× Faster Scientific Workflows'
date: 2026-12-15
description: Following the on-policy Harness Adapter strategy, we post-trained Inkling-2-Mini purely on verified self-play runs inside xcodon — cutting reasoning tokens by 52%, output tokens by 44%, and task runtime by 4.2× on BixBench-Verified-50 while keeping accuracy at 80%–84%.
sidebar: false
prev: false
next: false
outline: false
---

<div class="xb-frame" aria-hidden="true">
  <span class="k">ATG</span><span>self-play</span><span>verify</span><span>eff-sft</span><span>eff-rl</span><span>plan</span><span>run</span><span>report</span><span class="s">TAA</span>
</div>

<div class="xb-eyebrow">Post-training · Harness adaptation</div>

# Teaching `Inkling-2-Mini` to Think Concisely in `xcodon`: 52% Fewer Reasoning Tokens and 4.2× Faster Scientific Workflows

<p class="xb-lede">Following the <b>Harness Adapter</b> strategy introduced in <a href="https://huggingface.co/harness-hub/Inkling-2-Mini-pi-adapted" target="_blank" rel="noopener"><code>harness-hub/Inkling-2-Mini-pi-adapted</code></a> [4], we post-trained <a href="https://huggingface.co/thinkingmachines/Inkling-2-Mini" target="_blank" rel="noopener"><code>thinkingmachines/Inkling-2-Mini</code></a> [1] purely on <b>on-policy self-play runs</b> inside <code>xcodon --super</code> [2] — cutting <b>reasoning tokens by 52%</b>, <b>output tokens by 44%</b>, <b>total tokens by 29%</b>, and <b>task runtime by 4.2×</b> (<code>129 min</code> → <code>31 min</code>) on <b>BixBench-Verified-50</b> [3] while keeping accuracy at <b>80%–82%</b> (vs. <b>78%</b> Base, and <b>84%</b> for our peak-accuracy variant).</p>

<div class="xb-tags">
  <span>15 December 2026</span><span>Inkling-2-Mini</span><span>BixBench-Verified-50</span><span>On-policy self-play · Attention LoRA</span>
</div>

<div class="xb-stats">
  <div><b>−52%</b><span>fewer internal reasoning tokens across 50 held-out biology tasks (11.26M → 5.45M)</span></div>
  <div><b>4.2× faster</b><span>mean workflow runtime per problem (129 min → 31 min) with full speculative decoding speed</span></div>
  <div><b>80%–84%</b><span>BixBench-Verified-50 accuracy across our efficiency and peak-accuracy adapters (vs. 78% Base)</span></div>
</div>

<figure class="xb-figure">
  <a class="xb-shot" href="/blog/inkling-2-mini-xcodon/inkling_less_work_efficiency.png" target="_blank" rel="noopener">
    <img src="/blog/inkling-2-mini-xcodon/inkling_less_work_efficiency.png" width="1360" height="736" style="border-bottom: 0" alt="Same or higher BixBench-Verified-50 accuracy with 52% fewer reasoning tokens and up to 4.2x faster runtime">
  </a>
  <figcaption>Figure 1. Paired evaluation across all 50 held-out BixBench-Verified-50 tasks in <code>xcodon --super</code> plan mode (high reasoning effort). Click any figure to open it full size.</figcaption>
</figure>

On a single *Pseudomonas aeruginosa* PA14 iron-depletion pathway analysis (`bix-26-q3`), Base `Inkling-2-Mini` spends **260 minutes**, **103 model calls**, and **510k internal thinking tokens** debating KEGG background gene-set semantics across **8 continuations** without finishing `benchmark_answer.md`; the adapted model (`Inkling-2-Mini-xcodon-eff-sft`) resolves the background check in one pass and writes full verified outputs in **30 minutes (`−89%`, `8.8×` faster)** with **29 calls (`−72%`)** and **14k thinking tokens (`−97%`)**:

<figure class="xb-figure">
  <a class="xb-shot" href="/blog/inkling-2-mini-xcodon/inkling_same_task_runs.png" target="_blank" rel="noopener">
    <img src="/blog/inkling-2-mini-xcodon/inkling_same_task_runs.png" width="1320" height="748" style="border-bottom: 0" loading="lazy" alt="Same BixBench-Verified-50 task under xcodon: Base Inkling-2-Mini vs. Inkling-2-Mini-xcodon-eff-sft">
  </a>
  <figcaption>Figure 2. Side-by-side run comparison on <code>bix-26-q3</code> (<i>P. aeruginosa</i> PA14 FeMinus DESeq2 + KEGG ABC transporters ORA) under identical <code>xcodon --super</code> settings.</figcaption>
</figure>

<div class="xb-featno">01 · The bottleneck</div>

## The Challenge: Over-Thinking in Multi-Step Scientific Agents

`Inkling-2-Mini` [1] is already strong at coding and tool use, so when placed inside a scientific research agent like **`xcodon --super`** [2] — which breaks problems into structured steps, attaches Coala domain skills, and runs Python/R scripts in isolated containers — its main bottleneck is not capability, but **harness efficiency**:

- On a typical 50-to-80-turn bioinformatics analysis at `high` reasoning effort, Base `Inkling-2-Mini` spends **~90% of its generated tokens inside internal thoughts** before routine file checks or script calls.
- Over 50 real-world problems in **`BixBench-Verified-50`** [3], Base `Inkling-2-Mini` averaged **2.1 hours (`7,732s`)** and **4.84M tokens** per task.

As [`harness-hub/Inkling-2-Mini-pi-adapted`](https://huggingface.co/harness-hub/Inkling-2-Mini-pi-adapted) [4] demonstrated for the `pi` coding agent (*"same accuracy, with much less work"* — cutting tool calls by 22%–33% and output tokens by ~40%), adapting a reasoning model directly to its target harness can eliminate wasted steps and timeouts without needing an external teacher model. We adapted and extended that strategy to **`xcodon --super` scientific workflows**.

<div class="xb-featno">02 · Three core findings</div>

## What Matters Most for Concise Scientific Workflows

### 1. Structured `plan` Mode Beats `direct` Mode by >2× on Efficiency
Testing Base and fine-tuned models across `300` full benchmark runs showed that `xcodon --super`'s structured **`plan` mode** [2] is far more natural for `Inkling-2-Mini` than `direct` mode — using **`2.3×` fewer tokens** (`242M` vs. `554M`) and finishing **`2.4×` faster**, while fine-tuning eliminated hallucinated tool names (`22 → 0`) and boosted native Coala R container usage by **`+75%`**.

### 2. More Thinking Does Not Mean Higher Accuracy
When we ran Base `Inkling-2-Mini` on `48` held-out training problems in `xcodon --super` `plan` mode across `low`, `medium`, and `high` reasoning effort:

| Reasoning Effort | Tasks Solved (`Pass@1`) | Mean Reasoning Tokens / Task |
| :--- | :---: | :---: |
| **`low`** | **`68.8%` (`33 / 48`)** | **`50.5K`** |
| **`medium`** | `64.6%` (`31 / 48`) | **`48.6K`** |
| **`high`** | `56.2%` (`27 / 48`) | `85.0K` |
| **Combined (`low` + `medium` + `high`)** | **`85.4%` (`41 / 48`)** | — |

At `high` effort, the model frequently second-guessed working analyses or hit step timeouts. **`low` effort solved +12.6% more tasks using 41% fewer reasoning tokens**, while `medium`/`high` still solved a handful of harder statistical problems (`85.4%` combined).

<figure class="xb-figure">
  <a class="xb-shot" href="/blog/inkling-2-mini-xcodon/inkling_harness_and_effort.png" target="_blank" rel="noopener">
    <img src="/blog/inkling-2-mini-xcodon/inkling_harness_and_effort.png" width="1320" height="726" style="border-bottom: 0" loading="lazy" alt="Harness mode token savings (Plan vs. Direct) and multi-effort training self-play pass rates">
  </a>
  <figcaption>Figure 3. Left: Total token footprint across all 50 BixBench-Verified-50 tasks in Direct mode vs. Plan mode. Right: Multi-effort training self-play solve rates across 48 non-overlapping problems.</figcaption>
</figure>

### 3. Adapting the Harness-Adapter Recipe to Scientific Self-Play
We combined the core design choices of `Inkling-2-Mini-pi-adapted` [4] with multi-effort scientific self-play so training fits on a single `2× A100-40GB` node:

<figure class="xb-figure">
  <div class="xb-flow" role="img" aria-label="Post-training pipeline: multi-effort self-play in xcodon, automated verification and efficiency scoring, Stage 1 concise SFT, and Stage 2 efficiency RL">
    <div class="xb-node"><div class="tag">Self-play</div><div class="t">Multi-effort rollouts</div><div class="d">Run low, medium and high effort inside xcodon plan mode</div></div>
    <div class="xb-node"><div class="tag">Verify</div><div class="t">Score efficiency</div><div class="d">Keep verified passes; penalize excess thinking and retries</div></div>
    <div class="xb-node hl"><div class="tag">Stage 1 · SFT</div><div class="t">Shortest verified pass</div><div class="d">Train on the single cleanest trajectory per task</div></div>
    <div class="xb-node hl"><div class="tag">Stage 2 · RL</div><div class="t">Concise vs. bloated</div><div class="d">Contrast >2× shorter passes against verbose passes</div></div>
  </div>
  <figcaption>Figure 4. Two-stage on-policy post-training recipe for <code>Inkling-2-Mini</code> inside <code>xcodon --super</code>.</figcaption>
</figure>

- **Stage 1 (`Eff-SFT`):** Fine-tune on only the **single most concise verified passing run** per problem, penalizing internal thought length and failed tool retries while **never** penalizing final report quality.
- **Stage 2 (`Eff-RL`):** Pair **concise passing runs against bloated passing runs** on the exact same task (`>2×` reasoning token gap, both 100% correct) so the model actively avoids unnecessary rumination and redundant tool loops even when evaluated at `EFFORT=high`.
- **Attention-Only LoRA + Speculative Decoding [4]:** Following `Inkling-2-Mini-pi-adapted`, we freeze all 128 MoE experts and train only attention projections (`r = 32`), preserving full compatibility with `dspark` speculative decoding (`89.4%` draft acceptance, `~1,625 tokens/s` per `2× A100` server).

<div class="xb-eyebrow xb-results">Benchmark evaluation</div>

## Results on `BixBench-Verified-50` (`xcodon --super` `plan` Mode)

<figure class="xb-figure">
  <a class="xb-shot" href="/blog/inkling-2-mini-xcodon/inkling_time_to_solve.png" target="_blank" rel="noopener">
    <img src="/blog/inkling-2-mini-xcodon/inkling_time_to_solve.png" width="1320" height="726" style="border-bottom: 0" loading="lazy" alt="Cumulative BixBench-Verified-50 accuracy and workflow completion speed over wall-clock time">
  </a>
  <figcaption>Figure 5. Cumulative share of BixBench-Verified-50 problems solved (left) and finished (right) as a function of wall-clock time per task.</figcaption>
</figure>

Under a wall-clock time budget, `xcodon-eff-rl` reaches Base `Inkling-2-Mini`'s final **78%** accuracy in **78 minutes** rather than **480 minutes** and finishes **86%** of all 50 workflows within the first hour (vs. **46%** for Base Plan and **8%** for Base Direct, reaching **100%** completion by **115 minutes**), while `xcodon-eff-sft` climbs to **82%** by **184 minutes**.

All models were evaluated on **`BixBench-Verified-50`** [3] with the exact same benchmark settings (`EFFORT=high`, `N = 50` held-out tasks, zero overlap with training data):

| Model | Accuracy (`/ 50`)\* | LLM Calls / Task | Reasoning Tokens (`50` tasks) | Output Tokens (`50` tasks) | Total Tokens (`50` tasks) | Mean Runtime / Task |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **Base (`Inkling-2-Mini`)** | `39 / 50` (`78%`) | `85.2` | `11.26M` | `13.58M` | `241.98M` | `129 min` (`7,732s`) |
| **Peak-Accuracy DPO (`xcodon-dpo`)** | **`42 / 50` (`84%`)** | `77.5` (`-9%`) | `9.92M` (`-12%`) | `11.56M` (`-15%`) | `215.33M` (`-11%`) | `102 min` (`1.3×` faster) |
| **Balanced Efficiency (`xcodon-eff-sft`)** | **`40–41 / 50` (`80–82%`)** | `63.9` (`-25%`) | **`5.45M` (`-52%`)** | **`7.63M` (`-44%`)** | `186.40M` (`-23%`) | `53 min` (`2.4×` faster) |
| **Fastest Efficiency (`xcodon-eff-rl`)** | **`40 / 50` (`80%`)** | **`60.8` (`-29%`)** | `6.74M` (`-40%`) | `7.82M` (`-42%`) | **`172.12M` (`-29%`)** | **`31 min` (`4.2×` faster)** |

*\*`xcodon-eff-sft` scores `40/50` (`80%`) on the strict automated heuristic+LLM grader and `41/50` (`82%`) on direct answers; `xcodon-eff-rl` scores `40/50` (`80%`) on direct answers (`37/50` raw heuristic due to gene names like `CD14` containing digits).*

Mirroring the ~25%–33% tool-call and ~40% output-token reductions reported by `Inkling-2-Mini-pi-adapted` on coding benchmarks [4], our `xcodon` adapters cut LLM calls by **25%–29%**, output tokens by **42%–44%** (**52%** fewer reasoning tokens; **~3×** less thinking per tool call inside the main agent loop), and wall-clock runtime by up to **4.2×**.

::: tip One Extra Free Win in `xcodon` Config
About **35%** of the remaining reasoning tokens now come from single-shot plan-review calls rather than the main agent loop. Setting plan-review/validation effort to `low` in `xcodon` cuts total reasoning tokens by **68% vs. Base** with no model changes needed.
:::

<div class="xb-featno">03 · Model weights</div>

## Released Models on Hugging Face

All three adapters include both standard Hugging Face `peft` weights and ready-to-serve `vllm/` weights:

- **[`hubentu/Inkling-2-Mini-xcodon-eff-sft`](https://huggingface.co/hubentu/Inkling-2-Mini-xcodon-eff-sft) (Recommended Default):** Best balance of accuracy (`80%–82%`) and concise reasoning (`-52%` reasoning tokens, `2.4×` faster).
- **[`hubentu/Inkling-2-Mini-xcodon-eff-rl`](https://huggingface.co/hubentu/Inkling-2-Mini-xcodon-eff-rl) (Lowest Cost & Latency):** Lowest total token footprint (`-29%` total tokens, `-29%` LLM calls) and **`4.2×` faster** runtime (`31 min`/task) at `80%` accuracy.
- **[`hubentu/Inkling-2-Mini-xcodon-dpo`](https://huggingface.co/hubentu/Inkling-2-Mini-xcodon-dpo) (Maximum Accuracy):** Highest overall `BixBench-Verified-50` score (**`84%` = `42/50`**) when token budget is unconstrained.

## References

1. **Thinking Machines Lab** (2026). *Inkling-2-Mini*. Hugging Face Model Hub. [huggingface.co/thinkingmachines/Inkling-2-Mini](https://huggingface.co/thinkingmachines/Inkling-2-Mini)
2. **xcodon-ai** (2026). *xcodon: Academic Research Agent That Executes Locally and Reproducibly*. [xcodon-ai.github.io](https://xcodon-ai.github.io/)
3. **Mitchener, L., Laurent, J. M., Andonian, A., Tenmann, B., Narayanan, S., Wellawatte, G. P., White, A., Sani, L., & Rodriques, S. G.** (2025). *BixBench: A Comprehensive Benchmark for LLM-based Agents in Computational Biology*. arXiv:2503.00096. [arxiv.org/abs/2503.00096](https://arxiv.org/abs/2503.00096)
4. **Harness Hub / Hugging Face** (2026). *Inkling-2-Mini-pi-adapted: Harness Adapter for Inkling-2-Mini*. Hugging Face Model Hub. [huggingface.co/harness-hub/Inkling-2-Mini-pi-adapted](https://huggingface.co/harness-hub/Inkling-2-Mini-pi-adapted)

<p class="xb-foot">Evaluated on BixBench-Verified-50 (50 held-out computational biology tasks) with xcodon --super plan mode and vLLM speculative decoding.</p>
