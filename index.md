---
layout: home

hero:
  name: '<span class="x-mark">x</span>codon'
  text: "A Model-Agnostic Research EXecution Layer for AI-Enabled Science"
  tagline: "Turns a paper or research plan into an analysis that actually runs. Use any model, including local ones. Tools run in containers on your own machine. Every step is checked and kept on the record, so others can reproduce the result."
  actions:
    - theme: brand
      text: Get started
      link: /guide
    - theme: alt
      text: Documentation
      link: /docs
    - theme: alt
      text: GitHub
      link: https://github.com/xcodon-ai/xcodon

features:
  - icon: 📋
    title: Plan, then work the checklist
    details: From a PDF, a URL or your own plan, xcodon writes a research plan with a step-by-step checklist and works through it, asking before it runs anything.
  - icon: 🧰
    title: Real command-line tools
    details: Thousands of bioinformatics CLIs and workflows through Coala MCP toolsets, plus Python and R executed in containers — reproducible, not simulated.
  - icon: 🧩
    title: Community skills
    details: Planning names the methods your aim needs, finds matching skills on skills.sh, checks each one against your plan, and installs the good ones into the project.
  - icon: 🧠
    title: Self-evolution
    details: Project and host memory, planning context from your own domain notes, and a reflection pass that turns repeated fixes into durable skills the next run inherits.
  - icon: 📓
    title: Everything on the record
    details: An append-only notebook of every action, a readable report, and a check on each step before the run is allowed to finish.
  - icon: 📦
    title: Standalone apps
    details: Package a validated pipeline as a small application with typed inputs and outputs, runnable from a browser form or the command line.
  - icon: 🖥️
    title: Terminal or browser
    details: A full-screen terminal UI, or a local web workbench with the chat beside your project files and an editor. Release wheels bundle the UI.
  - icon: 🤖
    title: Headless & automation
    details: One-command unattended runs for batches, host-wide API keys and defaults, and an autonomous super mode that paces itself through the checklist.
---

## Overview

**xcodon** is a Python command-line tool and local web app that runs an LLM agent on a research project. Each project is a folder with a plan, your inputs, the agent's workspace and its outputs. The agent reads the paper, plans, runs analyses through reproducible tools, and writes down what it did so you can check it.

It runs on Linux, macOS, HPC (high-performance computing) clusters, and Windows inside WSL2 (Windows Subsystem for Linux).

### Install

One command installs xcodon. It needs no root access and brings its own Python:

```bash
curl -fsSL https://xcodon.ai/install.sh | bash
```

The [Guide](/guide#install) lists the installer's options and how to install from a checkout instead.

### Start

```bash
xcodon onboard                                  # web UI in your browser
xcodon init myproject && xcodon run myproject   # or the terminal UI
```

Released under the **PolyForm Noncommercial License 1.0.0** — noncommercial use only.
