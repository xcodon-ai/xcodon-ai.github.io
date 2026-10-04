# Agent architecture and tools

How the xcodon agent loop fits together, what tools exist, how planning discovers domain skills, and how **Coala** (MCP toolsets + **coala-runtime**) plugs in.

## High-level flow

A **single agent loop** handles each user turn. Tool calls run with **cwd = project root**; each LLM round's tool output is capped by a **round tool-output budget** (`llm_round_tool_output_max_chars`, `llm_round_max_tool_calls`) and per-tool clipping (`checkpoint_tool_content_max_chars`); state is written back to the **checkpoint**, the LangGraph thread (`state/deepagents.sqlite`), the **harness** notebook, checklist progress, and the gate tables under `state/` — a zone the agent itself may not write. When the thread grows large, Deep Agents **SummarizationMiddleware** compacts older turns (automatic near context limits or on demand via **`/compact`**); summaries also feed **`outputs/plan_context_digest.md`**.

```mermaid
flowchart TB
  subgraph clients [Clients]
    TUI[TUI xcodon run]
    WEB[Browser workbench xcodon onboard]
    CLI[CLI run -m / codon plan]
  end

  subgraph core [Agent core]
    Loop[Deep Agents loop]
    Budget[Round tool-output budget]
    Comp[Summarization + /compact]
    Gate[Step gate → LLM judge → referee]
    Disc[Skill discovery skills.sh]
  end

  subgraph surface [Tool surface]
    Bi[Built-ins read/write/list zones, shell]
    MCP[MCP mcp__server__tool]
    Co[Coala search / invoke]
    Ex[Coala execute Python / R]
    Sk[Skills list / fetch / propose / apply]
    Dl[download_data, read_step_record]
    Ho[Handoff external CLI]
  end

  subgraph disk [Persistence]
    CP[state/checkpoint.json + deepagents.sqlite]
    HN[outputs/id_notebook.md]
    HR[outputs/id_report.md]
    GT[state/gate/]
  end

  TUI --> Loop
  WEB --> Loop
  CLI --> Loop
  Loop --> Budget
  Loop --> surface
  Loop --> Gate
  Disc --> Sk
  surface --> disk
  Gate --> GT
  Gate --> HR
  Comp --> CP
  Comp --> HN
```

## Major runtime features

| Area | Behavior |
|------|----------|
| **Super mode** | `xcodon run --super` or `super_mode: true`: disables execution approval and human-in-the-loop pauses; autonomous checklist pacing with continuation nudges (`super_mode_max_continuations`). |
| **Harness** | Append-only `outputs/<project_id>_notebook.md` (legacy `harness_notebook.md` is migrated automatically); `outputs/<project_id>_report.md` is derived for the Report tab (optional LLM pass per step via `harness_solution_llm`). Rebuild with `/codon report` (`fast` = heuristics only). |
| **Gate → judge → referee** | Each completed step first passes a **deterministic gate** (artifacts, declared checks, restrictions, plan-number bindings, Output consistency, sources, deliverables, claims) whose pass/fail table is persisted under `state/gate/` and shown to the agent with no LLM call. Green `analysis`/`synthesis` steps then go to the **LLM judge**; a `fail_fixable` verdict triggers a solution-LLM revision, a red gate an agent retry. Before a run may stop, one **referee review** reads the graded deliverables and can only append checklist steps for a missing piece. Switches: `harness_gate_enabled`, `harness_judge_enabled`, `harness_final_review_enabled` and their `*_max_rounds` ([Configuration](/configuration)). |
| **Checkpoint** | `state/checkpoint.json` resumes the session; LangGraph thread in `state/deepagents.sqlite`. Older tool bodies may be truncated in the checkpoint while full I/O remains in the notebook. |
| **Compaction** | Deep Agents **SummarizationMiddleware** (~85% context) + the on-demand `compact_conversation` tool and TUI **`/compact`**; side effects via `XCodonCompactionHooksMiddleware` → `outputs/plan_context_digest.md`, harness compaction log, memory hooks. `XCodonToolPairRepairMiddleware` repairs orphaned tool-call pairs before a request is sent. |
| **Prompt cache** | Stable system prefix + trailing volatile session block; LiteLLM `cache_control` when enabled (`prompt_cache.enabled`). OpenAI uses automatic prefix cache. Hot-load / compaction invalidate as expected. |
| **Skill discovery** | Planning and each focused checklist step search **skills.sh** for a matching domain skill, gate it with an LLM, and install it into `.agents/skills/` — see [below](#skill-discovery-skills-sh). |
| **Library skill prefetch** | When `tools.library_skill_prefetch` is true (default), xcodon runs **coala_search** → **coala skill** → **fetch_local_skill** before the first `write_workspace_file` that imports a library in an analysis script, and before the first `coala_execute_*` whose `packages` are undeclared, deferring the write/execute until SKILL.md is loaded. A **CLI the script installs itself** counts as a dependency as well — a `conda`/`mamba`/`micromamba create\|install` or `apt`/`yum`/`dnf install` command opening a string, an argv list or a script line — so a hand-rolled `micromamba create … hisat2` takes the same route rather than bypassing Coala entirely. |
| **Missing tool → registry** | With `tools.allow_coala_cli`, a `run_shell` or `coala_execute_*` result that shows a CLI is missing (`X: command not found`, `X not found`, `which: no X in`, or a shell `which X` that prints no path) gets a note when the Coala registry has an MCP toolset named exactly `X`: import it with `coala_invoke ["coala","mcp","X"]` rather than download it. A `curl`/`wget` of a program's release archive, or a `git clone` of its repository, is deferred once for the same reason; the same command runs on the next call. Each name is searched once per session. |
| **Redundant-read short-circuits** | Reading the checklist state, the notebook or the plan back returns a pointer instead of the body, and a session-scoped read cache answers repeated single-file reads. |
| **Repeat guard** | Identical `(tool, arguments)` calls beyond `same_tool_max_repeats` (default 5) are blocked in a turn; the block quotes what the first identical call returned. After three blocks of one call the turn ends, and super mode continues with a message that names the call ("Loop stopped"). Before every model call, a run of identical call/result pairs is shown to the model as one pair with a count; the saved history is unchanged. |
| **Script lint** | Agent-written analysis scripts are linted for swallowed exceptions and half-open-interval bugs; findings are attached as a note to the `coala_execute_*` call. |
| **Reflection** | After a clean turn (no tool calls), optional LLM reflection; may append `### Fix after retries` to project `memory/.../SKILL.md` when the transcript shows repeated failures then a fix (`reflection_enabled`). |
| **Memory hooks** | Deterministic `## Memory hook —` appends on failed-looking tool output and after compaction (`memory_hooks` in YAML). |
| **Wrap / tidy** | `/codon wrap` merges session + host memory skills under `~/.xcodon/memory/`. `/codon tidy` merges without session artifacts. |
| **CWL failures** | Terminal failures from CWL-backed MCP tools can append structured debug blocks to `outputs/cwl_failures.md` (`cwl_failure_reflection_enabled`); an auto-repair pass and a two-attempt retry policy run first. |

**Execution approval** (default on) keeps only read-only tools available until the user unlocks execution. Exact phrases such as `run it`, `execute`, `approved`, `ok to run`, `go ahead` always unlock; soft words (`proceed`, `ok`, `go`, `yes`, `run`) unlock only when the previous assistant turn showed fenced commands. **Super mode** skips the gate.

## TUI and slash commands

Tabs: **Chat** (Ctrl+1), **Notebook** (Ctrl+2 — the append-only harness notebook), **Report** (Ctrl+3 — the derived report), **Terminal** (Ctrl+5 — project-root shell), **Log** (Ctrl+6). Tab switches and many slash commands work while a turn is in progress; sending a **new** agent message waits until the turn ends. The browser workbench accepts the same `/codon …` commands.

| Command | Purpose |
|---------|---------|
| `/help`, `/exit` / `/quit` | Help; quit. |
| `/new` (`/fresh`, `/restart_session`, `/reset`) | Archive the session under `state/archive/` and start fresh. |
| `/model [ID]`, `/max-steps N` (`/steps`) | Change the model (opens the model wizard) or the per-message round cap. |
| `/mcp`, `/skill` | Reload MCP servers / list and fetch skills. |
| `/compact`, `/reflect`, `/cancel` | Compact the thread; run a reflection pass; cancel a wizard step. |
| `/chat`, `/output` (`/runtime`, `/mcplog`), `/report`, `/log`, `/terminal` (`/term`, `/shell`) | Switch tabs. |
| `/codon list`, `/codon goto [N]`, `/codon whereami` | Print the checklist; select a step; show focus, sub-tasks, harness status and next action. |
| `/codon done N`, `/codon pending N`, `/codon undo [N]` | Mark a step done / not done / undo the last mark. |
| `/codon split [N] [a \| b …]` | Add nested sub-tasks (manual titles or LLM auto-split). |
| `/codon validate [N \| ignore]` | On-demand scientific validation of a step; `ignore` records an override. |
| `/codon plan [focus]`, `/codon solution N` | One-shot plan call; print `#### Solution` for step N. |
| `/codon skill-domain [1 3 \| owner/repo@skill \| none \| local <path> \| apply \| keep]` | Resolve a pending domain-skill choice: accept discovered skills.sh candidates by number, name one, decline, pin a local skill for the whole plan, or accept / decline a proposed checklist re-partition. Bare: list what is pending. |
| `/codon skill-import <name \| path> [--step N] [--remove]` (alias `/codon skill`) | Attach your own skill to one checklist step (default: the step in progress); its `SKILL.md` and `scripts/` list go into that step's prompt, with no LLM fit check. A path outside the project is copied into `skills/`. Bare: list your skills and what is attached. |
| `/codon skill-gen [N …] [-m "prompt"] [--name NAME] [--force]` | Write a reusable skill to `skills/<name>/` (`SKILL.md` + `scripts/`) from the Solution and Output of steps N, a prompt, or both. Project paths and values become script arguments; scripts are syntax-checked, never run; nothing is attached. |
| `/codon report [fast] [N]`, `/codon sync-harness` | Rebuild the report; rebuild the notebook from `state/deepagents.sqlite`. |
| `/codon wrap`, `/codon tidy` | Merge durable notes into `~/.xcodon/memory/` (with / without session artifacts). |
| `/codon <agent>` | External CLI handoff (`gemini`, `gemini-cli`, `codex`, or a `handoff_cli_presets` key). |

**Ctrl+Shift+C** cancels the current run. **Ctrl+Q** quits.

First launch without a checkpoint runs **onboarding**: subject (PDF, article URL, your own plan markdown, a research template, or a software project URL — the last two write `inputs/research_template.md` or `inputs/software_project_*`) → data source (`paper` vs `own-data`) → **skill choice** → `outputs/research_plan.md`. PDFs are copied to `inputs/` and converted to **`<stem>.md`** plus optional **`<stem>_figures/`** (one PNG per figure) and **`<stem>_tables/`** (CSV). Article URLs write **`article_page.md`** with the same figure/table folders. **Headless onboarding** (no TUI) uses `xcodon run --super` with `--subject-kind`, `--subject`, and `--reproduction-mode` — see [Guide](/guide#running-unattended). With checkpoint messages, the session replays from the checkpoint tail.

Plan generation (onboarding, `/codon plan`, own-data regeneration) injects bundled **scientific-basics** and host **`~/.xcodon/memory/domain-instructions`** into the planner system prompt and runs with **`plan_reasoning_effort`** (default `high`) on **`plan_model`** when set (otherwise the session model); the agent loop's own budget is `agent_reasoning_effort`. A common split is a fast `model` for the loop with a stronger `plan_model` and `harness_validation_llm_model` for planning and review.

## Command line

```bash
xcodon init myproject [--base DIR] [--model|-M MODEL] [--max-steps N] [--container-engine ENGINE] [--runtime-r-image IMAGE] [--runtime-python-image IMAGE]
xcodon run myproject [-m "…"] [--super] [--preset paper|reproduce|strategy] [--resume|--fresh]
xcodon serve|onboard [--host 127.0.0.1] [--port 8420] [--base DIR] [--frontend-dist DIR]   # onboard: --rebuild --skip-build --no-open
xcodon list [--base DIR] [--json]
xcodon import PATH
xcodon webapp run NAME -p ID [--set id=value]
```

Default project folder is `./<project_id>/` relative to the current directory; `--base DIR` (on `init`, `run`, `serve`, `onboard`, `list`, `codon`) uses another parent. The TUI continues from `state/checkpoint.json` when it exists; one-shot `run -m` takes `--fresh` to ignore it or `--resume` to force it. Release wheels ship the built web UI under `xcodon/web/static/`; `XCODON_WEB_DIST` points at an alternative dist directory.

**Crash resume (super mode).** While a `run --super` is live it holds `state/run.lock`; only a normal return removes it. Rerun the same command after a crash (out-of-memory kill, Ctrl-C, reboot) and xcodon resumes it: it stops shell jobs the dead session left running (each job is recorded in `state/jobs/<id>/job.json`), moves empty files the crash cut off from `workspace/` and `outputs/` to `state/resume/<stamp>/quarantine/`, and puts a resume brief in front of the first message — done steps, the step to resume at, stopped jobs, quarantined and possibly incomplete files, and graded deliverables present or missing. The brief is saved as `state/resume/<stamp>/brief.md` and logged to the notebook. The conversation continues from `state/deepagents.sqlite`. A second run of a project whose run is still live exits with an error, even with `--fresh`; `--fresh` after a crash only stops the leftover jobs.

**Checklist commands** (`xcodon codon`, no agent loop; `-p/--project` is the default for every subcommand, bare `xcodon codon -p ID` prints the checklist):

```bash
xcodon codon whereami -p ID            # focus, nested sub-tasks, harness status, next action
xcodon codon goto -p ID [N]            # list steps, or select step N (saves state/tui_state.json)
xcodon codon done|pending|undo -p ID --step N
xcodon codon split -p ID N [titles…]   # nested sub-tasks (manual titles or LLM auto-split)
xcodon codon validate -p ID N          # on-demand scientific validation of step N
xcodon codon plan -p ID [-m "focus"] [--model M]
xcodon codon solution -p ID N          # print `#### Solution` for step N from the report
xcodon codon sync-harness -p ID        # rebuild outputs/<id>_notebook.md from state/deepagents.sqlite
xcodon codon skill-domain -p ID [CHOICE]   # resolve a pending domain-skill choice
xcodon codon skill-import -p ID NAME [--step N] [--remove]   # alias: codon skill
xcodon codon skill-gen -p ID [N …] [-m PROMPT] [--name NAME] [--force]
```

## Skill discovery (skills.sh)

Domain skills published on the open **skills.sh** index (a `SKILL.md` plus optional scripts) often already describe the pipeline a plan needs — fine-mapping, colocalization, differential expression. xcodon looks for them at two moments:

- **Before the plan** (onboarding): xcodon reads the paper's **Abstract, Methods and Code availability** (or the aim, when there is no Methods section) and the model splits the work into at most 8 **computational stages**, each with its method and the tools the paper names. Each stage's method, its assay (`bulk RNA-seq`, `DamID-seq`) and each named tool (without its version) are searched on skills.sh **alone** — the search returns nothing for long queries, and an assay finds skills where a tool name often returns off-topic ones. Each stage's candidates take every query's best hits in turn. Copies of one skill in several repositories count once. Every stage is judged by its own **LLM match gate** against only its own candidates, which accepts only a skill whose workflow *is* that stage's analysis (not a lookup of precomputed results, not a keyword coincidence). The menu lists the stages, the skill that covers each, and the stages no skill covers. The result is saved per paper, model and prompt version; `refresh` searches again. When the stage split gives nothing, the aim is matched as a whole, as before. In the TUI and web onboarding **you choose** among the judged candidates (`1 3`, `0` for none, `local <path>` for your own) before the plan is generated. `/codon plan` and unattended runs, when no choice was made in onboarding, run the same stage-first matching and install every skill a stage matched; a stage with an ambiguous verdict gets none, since nobody is there to choose. When the model gives no stages, the aim is matched as a whole, with a second search by the plan's step titles.
- **Per checklist step**: once per user message, the focused step is searched too; a matched skill is mapped onto the checklist stages it covers and applied only there, and it may propose a re-partition of the checklist (announced in the chat).

Fetching is over the same unauthenticated endpoints the `skills` CLI uses (`api/search`, `api/download`); the download API allows 60 requests per hour, so fetched directories are **cached for 24 h** under `~/.xcodon/cache/skills/` and, when the API refuses, the skill comes from a shallow **`git clone`**. Install tiers: the fetched directory → `coala skill` → the `SKILL.md` text alone, all into **`.agents/skills/<skill_id>/`**.

::: warning Third-party code
A match **downloads and installs third-party skill code into the project** and performs network I/O. Review `.agents/skills/` before running its scripts, restrict discovery to an owner with `tools.skill_finder_owner`, or set `tools.skill_finder_enabled: false`.
:::

Configuration: `tools.skill_finder_enabled`, `skill_finder_timeout_sec`, `skill_finder_max_candidates`, `skill_finder_owner` ([Configuration](/configuration#skill-discovery)).

## Tool catalog

### Built-ins

Zone-scoped path tools: **`read_workspace_file`**, **`write_workspace_file`**, **`read_inputs_file`**, **`read_outputs_file`**, **`list_project`**, **`list_workspace`**, **`import_project_data`**, **`resolve_pdf_path`**. Separately, the Deep Agents backend supplies `read_file` / `write_file` / `edit_file` / `ls` / `glob` / `write_todos` over the project root plus `/global-memory/` (→ `~/.xcodon/memory/`) and `/tmp/`.

- **`run_shell`**: enabled by default (`tools.allow_shell`; set false to remove it). With **`shell_block_outside_project`** (default `true`), commands that scan or read outside the project home (except allowed paths like `/tmp`, and read-only `inputs/` symlinks to external datasets) are rejected. Also refused: host `python`/`R` interpreters (use `coala_execute_*`), host `docker`/`podman`, writes under `state/` or through external `inputs/` symlinks, large `cat` of `inputs/` files (`shell_refuse_inputs_read_bytes`), `head -n` beyond `shell_head_max_lines`, and dot-path listings (`.git`, `.env`, `.agents/`). Each job runs under a memory ceiling (`shell_job_memory_max`, default 80% of RAM) in a systemd user scope, so a runaway is killed inside its own cgroup rather than taking the machine down; run **one sample at a time** and use the tool's own `--threads` option instead of one process per sample. **Long commands are waited for**, not killed: past `shell_timeout_sec` a command becomes a long job with a watcher (`state/jobs/<id>/watch.log`), detached children are waited for, a job whose CPU, output and writes all stop growing for `shell_job_stall_sec` is killed, and `shell_job_max_sec` (4 h) is the cap. The stall check samples only the job's own process group, so a quiet submission client (`srun`, `sbatch --wait`, `ssh host cmd`) looks idle — set `shell_job_stall_sec: 0` on HPC or remote hosts. `sleep` is refused — the harness owns the wait. Output is capped at `shell_output_max_chars`.
- **`download_data`**: Zenodo records via a container with md5/size verification, GEO series via `coala_execute_r` + GEOquery, other URLs via host `wget`/`curl` or a project script.
- **`read_step_record`**: the recorded gate / judge outcome of a checklist step.
- **`list_mcp_tools`** / **`describe_mcp_tool`**: inspect MCP tools rather than grepping CWL on disk.

Direct execution of **`.agents/mcps/<toolset>/run_mcp.py`** via shell is **blocked** — use MCP tool names instead.

### MCP (`mcp__<server>__<tool>`)

Stdio servers only, from the merged config ([MCP merge](#how-mcp-configuration-is-merged)); `env` entries cannot override the host `PATH` or loader variables. Optional **`mcp_tools_max`** caps how many MCP tools are exposed (`0` = uncapped; the tail is truncated).

After a successful **`coala_invoke`** `["coala","mcp", ...]`, xcodon **hot-registers** the new server so its `mcp__…` tools are available on the **next model round of the same turn**. Per-tool failure counters and captured stderr feed the CWL auto-repair pass.

### Coala registry: `coala_search` / `coala_invoke`

- **`coala_search`**: discover tools/skills in the Coala index. **One keyword per call** — whitespace-separated multi-term queries are rejected with a guardrail; issue separate searches per concept. Optional **`category`** filter (`nextflow`, `galaxy`, `cwl`) — prefer workflow categories for raw public data or multi-tool pipelines before individual CLI searches. Workflow toolsets are **prefixed** — `nf-<name>` (Nextflow), `Galaxy-<name>`, `cwl-<name>`; invoke the exact indexed id, never the bare name.
- **`coala_invoke`**: run Coala CLI-shaped invocations (e.g. **`coala mcp <toolset>`**, **`coala skill <name>`**) with **cwd = project root** so imports land under `.agents/mcps` and `.agents/skills`.

With **`tools.coala_dispatch_python: true`** (default), the **coala-client** library performs these steps without requiring a `coala` binary on `PATH`. Set `false` to force subprocess-based `coala`. **`tools.allow_coala_cli: false`** removes both tools from the loop.

`/codon plan` may still use Coala search (and optionally skill import) depending on **`plan_allow_coala_search`** and **`plan_allow_coala_skill_import`** even when **`allow_coala_cli`** is false for the main loop.

### Coala runtime: `coala_execute_python` / `coala_execute_r`

Container-backed execution goes through the MCP server whose **name** matches **`tools.coala_runtime_server`** (default **`coala-runtime`**). That server must expose the Coala runtime executor tools; the bundled **coala-runtime** skill describes them and is already in the system prompt (the model is told not to `fetch_local_skill` bundled skills).

**Backend:** **`coala-runtime`** uses **`COALA_CONTAINER_ENGINE`** or **`coala-runtime --engine …`** (**docker**, **podman**, **singularity**, **apptainer** — see upstream CLI). **`agent.yaml`** **`tools.coala_runtime_container_engine`** sets **`COALA_CONTAINER_ENGINE`** on the MCP subprocess (and optional **`coala_runtime_mcp_extra_env`**).

**Images and packages:** a call with `packages` builds or reuses an image labelled **`xcodon/<project>-<label>:latest`** (`built_image_label`, `save_built_image`, recorded in `workspace/container_artifacts.json`) with subset reuse and delta installs; `deps_backend` chooses the installer. Timeouts default to `coala_execute_timeout_sec` (3600 s — 1 h, the coala-runtime executor's own maximum) and are clamped at `coala_execute_timeout_max_sec`; a longer job belongs in `run_shell`.

**Mounts:** container-path keys map to host values; project-relative literals in scripts are normalised into the mounted prefixes, unresolved mismatches are rejected before the runtime starts, and CWL MCP outputs under `/tmp` are re-mounted.

If the server fails to start, other tools may still run.

### Skills

**`list_local_skills`**, **`fetch_local_skill`**, **`skill_propose_update`**, **`skill_apply_pending`** over project and host skills (`skill_auto_apply`, digests, `skill_digest_max_chars`). The two mutating tools are side-effect tools gated by execution approval and HITL. Bundled skills: `analysis-method-selection`, `coala-client`, `coala-runtime`, `cwl-commandlinetool`, `find-tools`, `scientific-basics`, `self-improving-agent`, `skill-creator`.

### External CLI handoff

**`/codon <name>`** (model-facing tool **`external_cli_handoff`**) runs a configured external CLI (`tools.external_cli`, plus **`handoff_cli_presets`** merged case-insensitively with the built-in `gemini`, `gemini-cli`, `codex`) with a timeout, handing over `handoff/prompt.md` — useful for escalating to another coding agent.

### Standalone apps (webapps)

A validated pipeline can be packaged as a **webapp**: `workspace/webapps/<name>/manifest.json` declares typed inputs, outputs and the command; the browser workbench renders a form with a **Run** button and `xcodon webapp run NAME -p ID [--set id=value]` runs the same path from the host CLI, honouring `tools.coala_runtime_container_engine`. Outputs land under `outputs/webapps/<name>/`.

## Project layout

Paths are relative to the **project root** unless noted.

| Path | Role |
|------|------|
| `agent.yaml` | Main agent configuration ([Configuration](/configuration)). `agent.yaml.bak` is the atomic-write backup used when the file is corrupt. |
| `HEARTBEAT.md` | Optional long-lived context injected into the system prompt (size capped by config). |
| `mcp.json` | Optional Coala/Cursor-style MCP server list at project root. |
| `mcp_servers.json` | Legacy alias for the same schema (merged before `mcp.json`; for duplicates **`mcp.json` wins**). |
| `.agents/mcps/mcp_servers.json` | Coala **`coala mcp`** imports merge entries here; hot-loaded in-session. |
| `.agents/skills/` | Imported Coala skills **and** third-party skills installed from skills.sh by the skill finder. |
| `inputs/`, `workspace/`, `outputs/` | Data and artifacts, indexed by the workspace VFS (`vfs_roots`); a tree plus delta is injected into the prompt up to `vfs_prompt_max_chars` (index cached in `state/vfs_index.json`). |
| `inputs/<stem>.md`, `inputs/<stem>_figures/`, `inputs/<stem>_tables/` | Article markdown, one PNG per captioned figure, CSV tables — from PDF onboarding (alongside `inputs/<stem>.pdf`). |
| `inputs/article_page.md`, `…_figures/`, `…_tables/` | The same from URL/HTML onboarding. |
| `inputs/research_template.md`, `inputs/software_project_*` | Template and software-project onboarding inputs. |
| `outputs/research_plan.md` | Plan produced during onboarding or supplied as a path. |
| `outputs/<project_id>_notebook.md` | Append-only session + tool log (legacy `harness_notebook.md` is renamed automatically). |
| `outputs/<project_id>_report.md` | Derived report for the Report tab (legacy `harness_report.md` / `harness_notebook_tidy.md` renamed automatically). |
| `outputs/plan_context_digest.md` | Compaction summaries for lighter `/codon plan` context. |
| `outputs/webapps/<name>/` | Outputs of project webapps. |
| `outputs/mcp_startup_last.txt`, `outputs/cwl_failures.md` | Recent MCP startup errors; optional debug log for terminal CWL MCP failures. |
| `workspace/webapps/<name>/manifest.json` | Webapp definition (typed inputs, declared outputs, command). |
| `workspace/container_artifacts.json` | Built container images recorded for reuse. |
| `state/checkpoint.json`, `state/deepagents.sqlite` | Resume state for the chat; the LangGraph thread. |
| `state/checklist_progress.json`, `state/tui_state.json` | Checklist done-marks and the current focus (`codon goto`). |
| `state/gate/` | Deterministic step-gate tables (written by the harness, not the agent). |
| `state/validation_overrides.json`, `state/skill_finder.json` | Validation overrides (`codon validate ignore`) and skill-discovery decisions. |
| `state/archive/` | Archived sessions after `/new`. |
| `handoff/prompt.md` | Prompt handed to an external CLI agent via `/codon <agent>`. |
| `memory/` | Project memory skills (reflection hooks, etc.). |
| `skills/`, `skills/_pending/` | Project skills (`SKILL.md` trees); proposals awaiting review when `skill_auto_apply: false`. |
| `~/.xcodon/.env`, `~/.xcodon/settings.json` | Host-wide API keys and model/env defaults. |
| `~/.xcodon/memory/<folder>/SKILL.md` | Host global memory (reflections, domain-instructions, …). |
| `~/.xcodon/cache/skills/` | 24 h cache of skill directories fetched from skills.sh. |

## How MCP configuration is merged

The runtime builds one ordered list of stdio MCP servers:

1. **`agent.yaml`** → `mcp_servers`
2. **Project root** → `mcp_servers.json` (if present), then **`mcp.json`** (later files override the same `name`)
3. **`.agents/mcps/mcp_servers.json`** (e.g. after `coala mcp …`) — **overrides** any same-named server from earlier steps
4. If no server named **`coala-runtime`** exists, a **default stub** (`command: coala-runtime`) is appended so `tools.coala_runtime_server` can resolve
5. **`tools.coala_runtime_container_engine`** / **`coala_runtime_mcp_extra_env`** inject **`COALA_CONTAINER_ENGINE`** (coala-runtime; same as **`--engine`**) onto the **`coala_runtime_server`** MCP entry; **`coala_mcp_container_engine`** drives **`coala mcp --container-runner`** during **`coala_invoke`** imports and sets **`COALA_MCP_CONTAINER_ENGINE`** on **`run_mcp.py`** servers ([Configuration](/configuration))

Python command lines are **normalized**: generic `python`/`python3` running Coala `run_mcp.py` use an interpreter that can import `coala.mcp_api` (probed from xcodon’s executable, then `python3`, then `python`). **xcodon does not read `~/.cursor/mcp.json`.** MCP **cwd** for stdio servers is the **project root**.

```mermaid
flowchart LR
  A[agent.yaml mcp_servers] --> M[merge by name]
  B[mcp_servers.json] --> M
  C[mcp.json] --> M
  D[.agents/mcps/mcp_servers.json] --> M
  M --> N[default coala-runtime if missing]
  N --> O[MCP bridge cwd = project root]
```

## Coala MCP and runtime ecosystem

**Coala** (Command-line LLM-agent Adapter) connects **CWL-described** tools to **MCP** so LLMs can run containerized, reproducible CLIs. In xcodon:

1. **Streamable / per-toolset MCP** — `coala mcp <toolset>` materializes `run_mcp.py` and CWL under **`.agents/mcps/<toolset>/`** and registers the server in **`.agents/mcps/mcp_servers.json`**. Tools surface as **`mcp__<server>__…`**.
2. **coala-runtime** — a separate stdio MCP server (e.g. `command: coala-runtime`) exposes **Python/R executors** in a container (**Docker** by default), selected via **`tools.coala_runtime_server`**. For **Singularity**, **Apptainer**, or **Podman**, set **`tools.coala_runtime_container_engine`** and optional **`tools.coala_runtime_mcp_extra_env`** in **`agent.yaml`** (see [Configuration](/configuration)).

**CWL MCP** **`coala mcp`** also accepts **`--container-runner`** (docker, podman, singularity, udocker); **`tools.coala_mcp_container_engine`** drives coala-client imports and subprocess **`coala mcp`** when **`coala_dispatch_python`** is off (**apptainer** is sent as **singularity**). Extra env for **`run_mcp.py`** processes: **`coala_mcp_extra_env`** plus **`COALA_MCP_CONTAINER_ENGINE`**.

Together they cover “discover and invoke many CLIs via MCP” and “run ad hoc notebooks/scripts in isolated containers.”

Further Coala background: [Coala documentation](https://github.com/coala-info) and the [Coala site](https://coala-info.github.io/) pattern (MCP + CWL).

## Context limits and mitigations

Long transcripts, large `research_plan.md` excerpts, many MCP tools, or huge tool outputs can hit provider limits. Mitigations include:

- Shorter threads (`run --fresh`, `/new`)
- **`llm_round_tool_output_max_chars`**, **`llm_round_max_tool_calls`** — the per-round tool-output budget
- **`checkpoint_keep_recent_tool_messages`**, **`checkpoint_tool_content_max_chars`**, **`plan_excerpt_max_chars`**, **`vfs_prompt_max_chars`**
- **`mcp_tools_max`**
- **`/compact`** and a model with a larger context window

## Troubleshooting

| Symptom | What to check |
|---------|----------------|
| `Connection closed` / `ModuleNotFoundError` for MCP | Install **coala** where `run_mcp.py` runs; see **`outputs/mcp_startup_last.txt`** and `/mcp` in the TUI. |
| MCP tools missing after import | They hot-load on the next model round of the same turn; otherwise `/mcp` to reload and confirm `.agents/mcps/mcp_servers.json`. |
| `command not found` for a CLI | After **`coala mcp`**, binaries live in the **container/toolset**, not the host — call **`mcp__…`** tools, not raw **`run_shell`** for that CLI. |
| Skill discovery finds nothing or the wrong skill | Check the chat notice and `state/skill_finder.json`; narrow with `skill_finder_owner`; pin your own with `/codon skill-domain local <path>`. HTTP 429 from skills.sh is expected under heavy use — the git-clone fallback and the 24 h cache take over. |
| Context window errors | `/compact`, the round tool-output budget, fewer MCP tools, or a bigger-context model. |

## Related

- [Guide](/guide) — install and first project.
- [Configuration](/configuration) — every `agent.yaml` key and environment variable.
- [Agent backend](/agent-backends) — Deep Agents runtime, summarization, the gate → judge → referee pipeline, HITL parity.
