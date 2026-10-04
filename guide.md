# Guide

Get xcodon running and start your first research project.

::: tip Renamed at 0.5.0
xcodon was **opencodon** until 0.4.x. The `opencodon` command and your existing `~/.opencodon` folder keep working for one release.
:::

## Requirements

- Python **3.12** or **3.13**.
- An API key for the model you want to use (for example `OPENAI_API_KEY`, `ANTHROPIC_API_KEY` or `GEMINI_API_KEY`).

## Install

```bash
uv venv .venv && source .venv/bin/activate
uv pip install -e ".[dev]"
xcodon --version
```

Put your API key in **`~/.xcodon/.env`** (one `KEY=value` per line) or export it in your shell. xcodon loads that file at startup.

## First project

```bash
xcodon init myproject
xcodon run myproject
```

`init` creates the folder `./myproject/` with its `agent.yaml`. `run` opens the terminal UI. On the first run xcodon **onboards** the project: you give it a paper (PDF or URL), your own plan, or a software project; say whether to reproduce the paper's data or use your own; pick any matching community skills it found; and it writes the research plan and checklist to `outputs/research_plan.md`. After that, just chat. The agent works through the checklist step by step, asks before it runs anything, and records everything it did in the notebook.

Prefer a browser? The same session runs in a local web UI:

```bash
xcodon onboard
```

It opens `http://127.0.0.1:8420` with the chat beside your project files.

## Everyday commands

| I want to… | Command |
|------------|---------|
| Ask one question without opening the UI | `xcodon run myproject -m "your question"` |
| Let the agent run without asking for approval | `xcodon run myproject --super` |
| See my projects | `xcodon list` |
| Register a project folder that already exists | `xcodon import /path/to/project` |
| See where the checklist stands | `xcodon codon whereami -p myproject` |
| Mark a step done or not done | `xcodon codon done -p myproject --step N` / `codon pending` |
| Rebuild the report | in the UI: `/codon report` |

Inside the UI, type `/help` for the full list of slash commands.

## Running unattended

For batch runs, skip the interactive onboarding by passing the subject on the command line:

```bash
xcodon run myproject --super \
  --subject-kind pdf --subject /path/to/paper.pdf --reproduction-mode paper
```

`--subject-kind` is one of `pdf`, `url`, `own-plan`, `template`, `software-project`; `--reproduction-mode` is `paper` or `own-data`.

## What is in a project

| Path | What it is for |
|------|----------------|
| `agent.yaml` | Settings: model, step limits, tools ([Configuration](/configuration)). |
| `inputs/` | The paper and your data. Onboarding puts the article markdown, figures and tables here. |
| `outputs/research_plan.md` | The plan and checklist the agent follows. |
| `outputs/<project>_notebook.md` | Everything the agent did, in order. |
| `outputs/<project>_report.md` | The readable report built from the notebook. |
| `workspace/` | Scripts and intermediate files the agent writes. |
| `skills/`, `memory/` | Notes the agent keeps for itself. |
| `state/` | Session and checkpoint state. Leave it alone. |

## Next

- [Documentation](/docs) — how the agent works, every setting, the tool catalog, development.
