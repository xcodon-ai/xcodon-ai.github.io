# Agent backend

xcodon uses a **single agent runtime**: LangGraph via [Deep Agents](https://docs.langchain.com/oss/python/deepagents/) (`run_deepagents_loop` in `agent/deepagents_loop.py`).

## Runtime overview

| Concern | Implementation |
|---------|----------------|
| Entry | `run_deepagents_loop` in `agent/deepagents_loop.py` |
| Orchestration | `create_deep_agent` (`agent/deepagents_integration.py`) |
| Primary state | `state/deepagents.sqlite` (LangGraph thread) + `state/checkpoint.json` bridge for TUI Chat tab |
| Session bootstrap | `begin_agent_session` in `agent/session.py` |
| Tool dispatch | `_dispatch_tool` in `agent/tool_dispatch.py`. Object arguments sent as JSON text are parsed first; a call the tool schema still rejects reaches dispatch, which returns the reason as the tool result |
| Chat model | `build_deepagents_chat_model` (`agent/deepagents_integration.py`): `agent_reasoning_effort` (default `high`), `llm_temperature` (default 0.2; omitted for models that refuse it), `llm_tool_choice` (default `auto`: no tool choice, except `required` once after a turn that answered in prose; a model or provider that refuses a forced choice gets it unforced) |
| Repeat guard / loop breaker | `agent/tool_repeat_guard.py` blocks repeated identical calls; `agent/loop_breaker.py` ends the graph run after three blocks of one call and collapses repeated call/result pairs in what the model sees |
| Context compression | Deep Agents built-in **SummarizationMiddleware** (~85% context) + on-demand `compact_conversation` tool |
| XCodon compaction hooks | `XCodonCompactionHooksMiddleware` → `outputs/plan_context_digest.md`, harness compaction log, memory hooks |
| Manual `/compact` | `force_compact_deepagents_thread` compacts the LangGraph sqlite thread (not checkpoint.json alone) |
| Per-round tool digest | Injected as LLM-visible `HumanMessage` after each completed tool round (matches legacy native behavior) |
| Reflection | Post-turn `run_reflection_pass`; optional `reflection_on_step_limit` on recursion limit |
| HITL / execution gate | `build_interrupt_on_map` + LangGraph `interrupt_on` (see parity note below) |
| Harness | `HarnessIncrementalSync` + `flush_harness_from_langgraph_values`; per-step **deterministic gate** (`agent/step_gate.py`, `harness_gate_enabled`) → **LLM judge** for analysis/synthesis steps (`agent/harness_validation_llm.py`, `harness_judge_enabled`) → optional solution-LLM revision; one end-of-run **referee review** (`agent/final_referee_review.py`, `harness_final_review_enabled`) that may append checklist steps |
| Provenance | `agent/provenance.py` writes `state/provenance/ledger.jsonl` (`tools.trace_executions`); `agent/provenance_checks.py` turns it into the `tool_ran`, `lineage`, `workload` and `source_used` gate rows |
| Step outcomes | `agent/step_blocking.py` (blocked steps, fabrication quarantine), `agent/tool_substitutes.py` (declared substitutes), `agent/block_review.py` (judge review of blocks and substitutes), `agent/stuck_detector.py` (unresolved steps), `agent/stale_steps.py` (reopen stale steps) |
| Skills | Deep Agents **SkillsMiddleware** (`omit_skill_digest=True` in system prompt — intentional vs native skill digest); research skills in three tiers (`plan_skill_context.py`, `skills_bootstrap.ON_DEMAND_BUNDLED_SKILLS`); live **library skill prefetch** gate in `tool_dispatch.py` |

## Context compression (replaces native `compaction.py`)

Deep Agents registers **SummarizationMiddleware** on every `create_deep_agent` call. xcodon adds:

1. **`create_summarization_tool_middleware`** — exposes `compact_conversation` so the **model** can compact on demand mid-turn. TUI `/compact` is a separate path (`force_compact_deepagents_thread`, see the table above).
2. **`XCodonCompactionHooksMiddleware`** — on each new `_summarization_event`, appends to `plan_context_digest.md`, logs harness compaction, and runs compaction memory hooks.
3. **`XCodonToolPairRepairMiddleware`** (`agent/message_tool_repair.py`) — repairs orphaned assistant tool-call / `ToolMessage` pairs before the request is sent.

Removed config keys (native-only, plan 013): `compaction_*`. Still used for `/codon plan`:

- `plan_context_digest_max_chars`, `plan_context_digest_file_max_chars`, `plan_digest_substance_min_chars`

## Validation pipeline (gate → judge → referee)

Each completed checklist step passes a **deterministic gate** first (`agent/step_gate.py`). Its families fall under three questions: data (`artifact`, `declared_check`, `row_key`, `quarantine`, `fabrication`, `lineage`, `workload`, `source_used`), method (`restriction`, `tool_ran`, `visual_check`) and outcome (`expected_number`, `output_consistency`, `claim`, `deliverable`, `expected_coverage`). A red gate is reported back to the agent as a table with no LLM call. Rows from `tool_ran`, `lineage`, `workload`, `source_used` and `fabrication` are evidence: a step red only on them still goes to the judge, and for `fabrication` alone the judge's verdict replaces the row (`harness_tidy.py`, `_EVIDENCE_FAMILIES`). Green `analysis` / `synthesis` steps then go to the **LLM judge** (`agent/harness_validation_llm.py`), with `harness_judge_max_rounds` solution-LLM revisions after a `fail_fixable`. `harness_judge_mechanical_steps` (default `false`) also judges `mechanical` steps. Before the run may stop, one **referee review** (`agent/final_referee_review.py`) reads the graded deliverables and can only append checklist steps for a missing piece of the investigation.

Budgets. The continuation budget per user message is `harness_gate_max_rounds + harness_judge_max_rounds` (`deepagents_loop.py`, `_validation_continuation_budget`); `harness_validation_max_continuations` applies only when the gate is disabled. One step is sent back at most `VALIDATION_ROUNDS_PER_STEP` (2) times (`harness_validation_continue.py`), so at the default `harness_gate_max_rounds: 3` that cap ends a step's rounds first. A fabrication finding gets its own `FABRICATION_ROUNDS_PER_STEP` (3) rounds outside the budget (`step_blocking.py`); then xcodon blocks the step and quarantines the files its runs wrote. A step out of rounds, or one whose failure returns with the same fingerprint (`stuck_detector.py`), is closed as unresolved: it stays done so the run goes on, and `run_manifest.json` lists it under `unresolved_steps`. User-facing detail: [Step validation](/agent#step-validation).

## HITL parity (native vs Deep Agents)

| Mechanism | Native (removed) | Deep Agents |
|-----------|-------------------|-------------|
| Pre-LLM tool filtering | `filter_tools_for_execution_approval` hid risky tools until user unlock | The function still runs inside `begin_agent_session` (`session.py`), but the deepagents loop discards that snapshot and binds the unfiltered tool list; **HumanInTheLoopMiddleware** interrupts before side-effect calls |
| Side-effect tool set | Read-only builtins + skills until unlock | `_DEEP_SIDE_EFFECT_TOOLS` + `_xcodon_side_effect_tool_names` in `build_interrupt_on_map` |
| Unlock signal | Prior-turn-aware (`run it` always; `proceed` only after fenced plan) | Same via `user_unlocked_execution(..., prior_messages=…)` → approve vs reject interrupt decisions |
| Super mode | Disables both gates | Same — empty `interrupt_on` map |

**Gap:** Native hid tools from the schema entirely pre-unlock; Deep Agents shows tools but blocks execution via interrupt. Behavior is equivalent for safety; UX differs (model may plan writes before interrupt).

## Historical note

Before plan 013, xcodon maintained a native LiteLLM loop (`run_agent_loop` in `agent/loop.py`) selectable via `backend: native`. That path was retired; shared code lives in `agent/session.py`, `agent/tool_dispatch.py`, and `agent/progress.py`.

## Related tests

- `tests/test_deepagents_loop.py`
- `tests/test_deepagents_compaction_hooks.py`
- `tests/test_deepagents_hot_load_rebuild.py`
- `tests/test_deepagents_checkpoint_bridge.py`
- `tests/test_tool_dispatch_watch.py`, `tests/test_tool_gate.py`
- `tests/test_step_gate.py`, `tests/test_provenance.py`, `tests/test_provenance_checks.py`
- `tests/test_step_blocking.py`, `tests/test_block_review.py`, `tests/test_stuck_detector.py`, `tests/test_stale_steps.py`
