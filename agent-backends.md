# Agent backend

xcodon uses a **single agent runtime**: LangGraph via [Deep Agents](https://docs.langchain.com/oss/python/deepagents/) (`run_deepagents_loop` in `agent/deepagents_loop.py`).

## Runtime overview

| Concern | Implementation |
|---------|----------------|
| Entry | `run_deepagents_loop` in `agent/deepagents_loop.py` |
| Orchestration | `create_deep_agent` (`agent/deepagents_integration.py`) |
| Primary state | `state/deepagents.sqlite` (LangGraph thread) + `state/checkpoint.json` bridge for TUI Chat tab |
| Session bootstrap | `begin_agent_session` in `agent/session.py` |
| Tool dispatch | `_dispatch_tool` in `agent/tool_dispatch.py` |
| Context compression | Deep Agents built-in **SummarizationMiddleware** (~85% context) + on-demand `compact_conversation` tool |
| XCodon compaction hooks | `XCodonCompactionHooksMiddleware` → `outputs/plan_context_digest.md`, harness compaction log, memory hooks |
| Manual `/compact` | `force_compact_deepagents_thread` compacts the LangGraph sqlite thread (not checkpoint.json alone) |
| Per-round tool digest | Injected as LLM-visible `HumanMessage` after each completed tool round (matches legacy native behavior) |
| Reflection | Post-turn `run_reflection_pass`; optional `reflection_on_step_limit` on recursion limit |
| HITL / execution gate | `build_interrupt_on_map` + LangGraph `interrupt_on` (see parity note below) |
| Harness | `HarnessIncrementalSync` + `flush_harness_from_langgraph_values`; per-step **deterministic gate** (`agent/step_gate.py`, `harness_gate_enabled`) → **LLM judge** for analysis/synthesis steps (`agent/harness_validation_llm.py`, `harness_judge_enabled`) → optional solution-LLM revision; one end-of-run **referee review** (`agent/final_referee_review.py`, `harness_final_review_enabled`) that may append checklist steps |
| Skills | Deep Agents **SkillsMiddleware** (`omit_skill_digest=True` in system prompt — intentional vs native skill digest); live **library skill prefetch** gate in `tool_dispatch.py` |

## Context compression (replaces native `compaction.py`)

Deep Agents registers **SummarizationMiddleware** on every `create_deep_agent` call. xcodon adds:

1. **`create_summarization_tool_middleware`** — exposes `compact_conversation` so the **model** can compact on demand mid-turn. TUI `/compact` is a separate path (`force_compact_deepagents_thread`, see the table above).
2. **`XCodonCompactionHooksMiddleware`** — on each new `_summarization_event`, appends to `plan_context_digest.md`, logs harness compaction, and runs compaction memory hooks.
3. **`XCodonToolPairRepairMiddleware`** (`agent/message_tool_repair.py`) — repairs orphaned assistant tool-call / `ToolMessage` pairs before the request is sent.

Removed config keys (native-only, plan 013): `compaction_*`. Still used for `/codon plan`:

- `plan_context_digest_max_chars`, `plan_context_digest_file_max_chars`, `plan_digest_substance_min_chars`

## Validation pipeline (gate → judge → referee)

Each completed checklist step passes a **deterministic gate** first (`agent/step_gate.py`): artifacts, declared checks, restrictions, plan-number bindings, Output consistency, sources, deliverables and claims. A red gate is reported back to the agent as a table with no LLM call; a step gets `harness_gate_max_rounds` rounds to clear it before it is marked `fail_blocked`. Green `analysis` / `synthesis` steps then go to the **LLM judge** (`agent/harness_validation_llm.py`), with `harness_judge_max_rounds` solution-LLM revisions after a `fail_fixable`. Before the run may stop, one **referee review** (`agent/final_referee_review.py`) reads the graded deliverables and can only append checklist steps for a missing piece of the investigation. The continuation budget per user message is `harness_gate_max_rounds + harness_judge_max_rounds` (`deepagents_loop.py`, `_validation_continuation_budget`); `harness_validation_max_continuations` applies only when the gate is disabled.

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
- `tests/test_tool_dispatch.py` (via migrated native dispatch tests)
