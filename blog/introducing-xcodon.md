---
title: 'xcodon: a research agent that runs the analysis and keeps the record'
date: 2026-12-04
description: Give it a research question, a paper or a code repository. It plans the work with you, runs the standard tools of your field, checks its own results, and leaves a record you can audit, resume or turn into an app.
sidebar: false
prev: false
next: false
outline: false
---

<div class="xb-frame" aria-hidden="true">
  <span class="k">ATG</span><span>plan</span><span>review</span><span>run</span><span>check</span><span>report</span><span>app</span><span>learn</span><span class="s">TAA</span>
</div>

<div class="xb-eyebrow">Project introduction</div>

# xcodon: a research agent that runs the analysis and keeps the record

<p class="xb-lede">Give it a research question, a paper or a code repository. It plans the work with you, runs the standard tools of your field, checks its own results, and leaves a record you can audit, resume or turn into an app.</p>

<div class="xb-tags">
  <span>4 December 2026</span><span>Version 0.6.1</span><span>Laptop · lab server · HPC cluster</span><span>Hosted or fully local models</span>
</div>

Most of us now use a chat model to write analysis code. It helps, but it stops at the code. You still install the tools, fight version conflicts, move data to the cluster, and check whether the numbers make sense. Next month you have to remember what you did and why.

xcodon does the rest of the job. It carries an analysis from question to result, and it keeps you in charge of every scientific decision.

<figure class="xb-figure">
  <div class="xb-cmpwrap">
    <table class="xb-compare">
      <thead><tr><th></th><th>Chat model alone</th><th>Coding agent</th><th class="x">xcodon</th></tr></thead>
      <tbody>
        <tr><td>Running tools</td><td>Writes code. You install and run it.</td><td>Runs commands in your shell and installs packages into your environment.</td><td class="yes">Finds the right tool among about 12,000 and runs it in a clean container. Nothing is installed on your system.</td></tr>
        <tr><td>Your role</td><td>You prompt, copy and paste.</td><td>You approve commands and file edits.</td><td class="yes">You review the analysis plan and decide the science at checkpoints.</td></tr>
        <tr><td>Catching errors</td><td>A fluent answer can hide a wrong number.</td><td>Checks that code runs and tests pass, not that the result is right.</td><td class="yes">Each step's claims are checked against its own computed results.</td></tr>
        <tr><td>Record</td><td>A chat history.</td><td>A session log and the changed files.</td><td class="yes">A full record of every command, result and decision, plus a report.</td></tr>
        <tr><td>Interruptions</td><td>Start over and re-explain.</td><td>Can reopen the chat, but the analysis state lives in the conversation.</td><td class="yes">Resumes from a saved plan and record, days later.</td></tr>
        <tr><td>Reuse</td><td>Copy the code and hope.</td><td>Leaves scripts you can rerun.</td><td class="yes">Packages the analysis as an app your lab can run on new data.</td></tr>
        <tr><td>Learning</td><td>Forgets your fixes when the session ends.</td><td>Keeps general notes and preferences.</td><td class="yes">Turns your methods and error fixes into skills it reuses.</td></tr>
        <tr><td>Sensitive data</td><td>Your context goes to the provider.</td><td>Usually tied to its vendor's hosted model.</td><td class="yes">Runs the model and the tools inside your institution.</td></tr>
      </tbody>
    </table>
  </div>
  <figcaption>Figure 1. How xcodon compares with a chat model and with a general coding agent, such as Claude Code or Codex. A coding agent runs code well. xcodon adds what a research analysis needs on top: tools, checks, a record, reuse and learning.</figcaption>
</figure>

<div class="xb-featno">01 · Reproduce a paper with you in charge</div>

## Reproduce a published analysis, step by step

Point xcodon at a paper and its data. It writes a step-by-step plan and explains each step in plain language before it runs. You approve the plan, change a method, or point to better data. The agent does the legwork, and you make the calls that need domain knowledge.

This matters because papers leave things out. In our case studies, xcodon reproduced many results on its own. Where it went wrong, a scientist's instruction put it back on track. One example: "evaluate on the held-out test variants, not by cross-validation." After that fix, the numbers matched the paper.

<figure class="xb-figure">
<DotPlot
  title="Reproduced vs. published values in two case studies"
  sub="AlphaGenome variant-effect analyses and a human lung spatial transcriptomic atlas"
  :min="0.2"
  :max="1.0"
  :ticks="[0.2, 0.4, 0.6, 0.8, 1.0]"
  :groups="[
    { name: 'AlphaGenome · QTL effects', rows: [
      { label: 'GTEx eQTL (Spearman)', pub: 0.50, rep: 0.505 },
      { label: 'Chromatin accessibility QTL', pub: 0.74, rep: 0.737 },
      { label: 'SPI1 binding QTL', pub: 0.55, rep: 0.549 } ] },
    { name: 'AlphaGenome · CAGI5 reporter assay', rows: [
      { label: 'Zero-shot DNase', pub: 0.562, rep: 0.569 },
      { label: 'DNase LASSO', pub: 0.630, rep: 0.632 },
      { label: 'Multimodal LASSO', pub: 0.654, rep: 0.659, before: 0.33, beforeText: '0.32–0.34' } ] },
    { name: 'Lung atlas · cross-platform composition', rows: [
      { label: 'Alveoli', pub: 0.93, rep: 0.946 },
      { label: 'Distal airway', pub: 0.88, rep: 0.917 },
      { label: 'Pulmonary artery', pub: 0.95, rep: 0.966 } ] },
  ]"
/>
<figcaption>Figure 2. The filled dots land on the open circles: reproduced values match the papers. The orange mark shows one analysis before a researcher corrected its design.</figcaption>
</figure>

<div class="xb-featno">02 · Catch mistakes early</div>

## Catch mistakes before they reach your figures

After each step, xcodon checks whether what the step *says* matches what its code *computed*. When something is off, it fixes the step before moving on. In our case studies, these checks caught three kinds of problems that a quick read would miss:

- **Claims that contradict the data.** For example, a step reports "up-regulated" while its own table shows the opposite.
- **Copied or typed-in numbers.** A step uses the paper's values instead of computing its own.
- **Answers tuned to match.** A cut-off chosen only because it reproduces the published percentage.

In one cancer-genomics task, a check found that a mutation filter never said how to handle silent mutations. After the fix, the top-ranked genes changed from *TTN* and *FRG1B*, long genes that pile up passenger mutations, to *TP53* and *SPOP*.

<div class="xb-featno">03 · The tools you already trust</div>

## Use about 12,000 tools without installing them

xcodon reaches the tools researchers already use: Bioconda command-line tools, Bioconductor, Python and R packages, and ready-made nf-core, Galaxy and CWL workflows. It finds the right one for each step and runs it in a clean container. Nothing gets installed on your system, and nothing breaks your other projects.

It also follows each tool's usage notes, so it uses the field's standard settings rather than guesses. When the right tool does not exist, it writes its own code.

<figure class="xb-figure">
<BarChart
  title="What xcodon can reach today"
  sub="11,985 tools, packages and workflows in the Coala catalogue"
  :max="4500"
  col-a="Type"
  col-b="Entries"
  :rows="[
    { label: 'Command-line tools', value: 4234, text: '4,234', tip: 'Mostly Bioconda', hl: true },
    { label: 'Bioconductor packages', value: 4181, text: '4,181', hl: true },
    { label: 'Python libraries', value: 883, text: '883', hl: true },
    { label: 'Galaxy workflows', value: 727, text: '727', hl: true },
    { label: 'R packages', value: 632, text: '632', hl: true },
    { label: 'Other libraries', value: 564, text: '564', hl: true },
    { label: 'Perl modules', value: 530, text: '530', hl: true },
    { label: 'Nextflow workflows', value: 134, text: '134', tip: 'Includes nf-core', hl: true },
    { label: 'CWL workflows', value: 100, text: '100', hl: true },
  ]"
/>
<figcaption>Figure 3. The catalogue grows on its own schedule. New tools become available without a new xcodon release. Browse it at <a href="https://coala.info/mp/" target="_blank" rel="noopener">coala.info</a>.</figcaption>
</figure>

<div class="xb-featno">04 · From analysis to app</div>

## Turn a finished analysis into an app for your lab

A good analysis should not need the agent every time. Once a workflow works, xcodon can package it as a small app that runs in a web browser on your own computer. Colleagues upload their files, set a few options, and get a report. They never touch the command line.

<div class="xb-case">
  <div class="xb-eyebrow">Case study · checking CRISPR-edited mice</div>
  <p>Genome-editing labs check edited mice with Nanopore long reads. The published methods work, but they need the command line, and online tools need you to upload your data.</p>
  <p>With the lab's scientists reviewing each step, xcodon rebuilt a published workflow. It reproduced the paper's results, including two unintended point mutations. Then it packaged the workflow as a local app. The app shows each read set on an annotated map of the intended allele.</p>
</div>

<figure class="xb-figure">
  <div class="xb-shots">
    <a class="xb-shot" href="/blog/introducing-xcodon/crispr-app-summary.webp" target="_blank" rel="noopener">
      <img src="/blog/introducing-xcodon/crispr-app-summary.webp" width="685" height="670" loading="lazy" alt="CRISPR Allele Validation app: input files, edit target and homology arms, read summary cards, and a table of detected loxP and lox2272 sites">
      <span class="xb-shot-cap"><b>Set up and summary.</b> Drop in reads and references. Get read counts, edit frequency, and every loxP site checked against the design.</span>
    </a>
    <a class="xb-shot" href="/blog/introducing-xcodon/crispr-app-igv.webp" target="_blank" rel="noopener">
      <img src="/blog/introducing-xcodon/crispr-app-igv.webp" width="685" height="417" loading="lazy" alt="Built-in genome browser view: edited reads in green above all filtered reads in blue, aligned across the Cx3cl1 locus">
      <span class="xb-shot-cap"><b>Reads in a built-in genome browser.</b> Edited reads (green) sit above all reads (blue), so you see the allele at a glance.</span>
    </a>
  </div>
  <figcaption>Figure 4. The CRISPR Allele Validation app as a genome-editing core uses it, here on a Cx3cl1 floxed knock-in founder. Click a panel to open it full size.</figcaption>
</figure>

<div class="xb-stats">
  <div><b>20+</b><span>more mouse projects analyzed by a genome-editing core, with no agent involved</span></div>
  <div><b>~2 h → 10 min</b><span>hands-on time per sample, estimated from routine use</span></div>
  <div><b>0</b><span>sequencing files uploaded to an outside server</span></div>
</div>

The core now finds bad alleles, such as incomplete insertions or extra deletions, before breeding. Unsuitable founders are dropped early, which saves months of breeding.

<div class="xb-featno">05 · Audit and resume</div>

## Show how you got every number, and pick up where you left off

Every project is a plain folder. It holds the plan, the scripts, the results, and a full record of each command and decision. You can trace any number in the final report back to the code that produced it. That makes methods sections, reviewer questions and handovers to a new student much easier.

If a job crashes, a cluster allocation ends, or you come back next week, xcodon resumes where it stopped.

<div class="xb-featno">06 · Learns from your work</div>

## Gets better with every project you run

A chat model forgets your fixes when the session ends. xcodon keeps them, and it turns them into skills it reuses.

- **Lessons from errors.** When a fix takes several tries, xcodon writes down what went wrong and what worked. If the same problem comes back, it already knows the answer.
- **Your methods as skills.** A finished analysis can become a personal skill. Your paths, sample names and thresholds become options, and the decisions and pitfalls stay in.
- **You decide when it learns.** After a project, you ask xcodon to fold what it learned into notes it shares across projects. It checks each note against the project's record first. Every new project starts with them.

Everything is stored as plain text files you can read, edit and share with your lab. The model itself never changes, so you can switch models and keep what xcodon has learned.

<figure class="xb-figure">
  <div class="xb-flow" role="img" aria-label="Learning cycle: run a project, record lessons, turn methods into skills, start the next project with them">
    <div class="xb-node"><div class="tag">Run</div><div class="t">Do the analysis</div><div class="d">Steps, errors and fixes all go into the record</div></div>
    <div class="xb-node"><div class="tag">Reflect</div><div class="t">Write the lesson</div><div class="d">What failed, what fixed it, how often it recurs</div></div>
    <div class="xb-node you"><div class="tag">You choose</div><div class="t">Make it a skill</div><div class="d">Keep the methods and lessons that are worth reusing</div></div>
    <div class="xb-node hl"><div class="tag">Reuse</div><div class="t">Next project starts ahead</div><div class="d">Plans follow your skills, and old errors are avoided</div></div>
  </div>
  <div class="xb-loop">↺ each project feeds the next, so your agent grows with your lab</div>
  <figcaption>Figure 5. The learning cycle. Your study, your experience and your error fixes become personal skills.</figcaption>
</figure>

<div class="xb-featno">07 · Your data stays home</div>

## Keep sensitive data inside your institution

Running tools on your own machine is not enough if the prompts go to an outside AI service. xcodon can use a model that runs on your own hardware. We tested this with an open model on a local server: the model, the analysis, and all records stayed on that system. No data left it.

It runs on a laptop, a lab server or an HPC cluster. Installing needs no administrator rights, and it works on clusters that do not allow Docker. Use it from a terminal, from a browser, or inside a batch job.

<div class="xb-eyebrow xb-results">Results</div>

## How it does on public benchmarks

We ran xcodon on five public benchmarks with no human help and compared it with published results from other systems.

<figure class="xb-figure">
<div class="xb-multi">
<div class="span">
<BarChart
  title="Terminal-Bench-Science · life sciences"
  sub="% of task runs solved · 19 tasks × 3 rounds · starts from raw EEG, MRI, microscopy, sequencing and clinical data"
  :max="80"
  col-a="Model · agent"
  col-b="Runs resolved"
  :rows="[
    { label: 'xcodon · Gemini 4 Carbon', value: 75.4, text: '75.4% ± 5.7', tip: '43 of 57 runs (14, 14 and 15 per round) · 18 of 19 tasks solved at least once · 396 of 423 verifier tests passed', hl: true },
    { label: 'GPT-6 Astra · Codex', value: 59.6, text: '59.6%', tip: 'Leaderboard: GPT-6 Astra with Codex' },
    { label: 'mini-SWE-agent · Gemini 4 Carbon', value: 56.1, text: '56.1% ± 6.6', tip: 'Our run of mini-SWE-agent with the same model as xcodon · 32 of 57 runs · 384 of 420 verifier tests passed' },
    { label: 'Claude Opus 5.5 · Claude Code', value: 54.4, text: '54.4%', tip: 'Leaderboard: Claude Opus 5.5 with Claude Code' },
    { label: 'Fable 5.1 · Claude Code', value: 38.6, text: '38.6%', tip: 'Leaderboard: Fable 5.1 with Claude Code' },
    { label: 'xcodon · Gemini 3.8 Flash', value: 33.3, text: '33.3% ± 6.2', tip: '19 of 57 runs · ± 6.2% SE · 340 of 423 verifier tests passed', hl: true },
    { label: 'mini-SWE-agent · Gemini 3.8 Flash', value: 14.0, text: '14.0% ± 4.6', tip: 'Leaderboard: mini-SWE-agent, same model as xcodon · ± 4.6% SE' },
  ]"
/>
</div>
<BarChart
  title="BixBench-Verified-50"
  sub="% of 50 tasks solved on the first try"
  :max="100"
  col-a="System"
  col-b="Pass@1 %"
  :rows="[
    { label: 'xcodon · Gemini 3.8 Flash', value: 98.0, text: '98.0', tip: '49 of 50 · 95% CI 89.5–99.6', hl: true },
    { label: 'OmicOS · DeepSeek v4 Pro', value: 90.0, text: '90.0', tip: 'Published' },
    { label: 'Biomni Lab · Claude', value: 88.7, text: '88.7', tip: 'Published, Claude-based model' },
  ]"
/>
<BarChart
  title="BiomniBench-DA"
  sub="Mean expert-rubric score, 50 tasks"
  :max="100"
  col-a="System"
  col-b="Mean score"
  :rows="[
    { label: 'xcodon · Gemini 3.8 Flash', value: 76.1, text: '76.1', tip: '25 tasks ≥ 80, 13 at 100', hl: true },
    { label: 'xcodon · DeepSeek v4 Flash', value: 74.5, text: '74.5', tip: '22 tasks ≥ 80, 8 at 100', hl: true },
    { label: 'xcodon · Qwen3.8-27B local', value: 58.8, text: '58.8', tip: 'Fully local Qwen3.8-27B on SGLang; no data left the system', hl: true },
  ]"
/>
</div>
<figcaption>Figure 6. Accent bars are xcodon. On Terminal-Bench-Science, xcodon solved more runs than a minimal agent using the same model: 75% against 56% with Gemini 4 Carbon, and more than twice as many with Gemini 3.8 Flash. The fully local run kept all data in-house.</figcaption>
</figure>

<div class="xb-stats">
  <div><b>43 / 57</b><span>Terminal-Bench-Science life runs solved with Gemini 4 Carbon, and 18 of the 19 tasks solved at least once</span></div>
  <div><b>94 / 100</b><span>CompBioBench tasks solved, the top score among entries with the same model</span></div>
  <div><b>35 / 40</b><span>computational chemistry tasks solved, with no chemistry setup</span></div>
</div>

## Where it still needs you

- **It does not replace your judgment.** The checks catch many errors, but not all. In one case, a step copied published values and still passed. A scientist found it in the record. Read the record, not only the verdict.
- **Results can vary between runs.** For important analyses, review the plan and the key steps.
- **Big cluster jobs run in one allocation.** Sending each step as its own cluster job is on the roadmap.

## Try it

Install with one command. It works on Linux, macOS, HPC clusters and Windows (WSL2), with no administrator rights.

```bash
curl -fsSL https://xcodon.ai/install.sh | bash
```

Create a project and start it in the terminal:

```bash
xcodon init my-project
xcodon run --project my-project
```

Or open it in your browser:

```bash
xcodon onboard
```

Guides: the [Guide](/guide) and the [documentation](/docs). Code: [github.com/xcodon-ai/xcodon](https://github.com/xcodon-ai/xcodon). Tool catalogue: [coala.info](https://coala.info/mp/).

<p class="xb-note">If you try it on your own data, tell us where it needed your help first. That is the most useful feedback we can get.</p>

<p class="xb-foot">Numbers come from the xcodon manuscript in preparation (December 2026) and are not yet peer reviewed.</p>
