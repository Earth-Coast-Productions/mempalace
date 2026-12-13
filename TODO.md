# mempalace: open follow-ups

Open work only. Finished items are in `docs/todo-archive-2026.md` and `CHANGELOG.md`.

## Watching upstream

- [ ] **Watch mcp-proxy for inbound OAuth-discovery handling.** If a future release adds a path-rewriter or canned-response option for the well-known URLs, the Caddy shim could be retired in favor of in-proxy handling. Not blocking; the Caddy layer is small and stable.

## Possible improvements

- [ ] **Potential: evaluate Hindsight (vectorize-io) as a memory-engine replacement.** 2026-07-07, raised by artem after the Nth delivery-stack outage. [Hindsight](https://github.com/vectorize-io/hindsight) (18k★, MIT, active, F500 production) is a stronger *engine* than mempalace: hybrid vector+graph+temporal+BM25 retrieval (4 strategies + RRF), a "World/Experiences/Mental-Models" learning model, self-hostable via Docker with embedded Postgres. **Deciding factors are NOT engine quality:** (1) **no MCP server** — Hindsight is REST/SDK/CLI/LLM-wrapper only; the whole fleet integrates via MCP, so adoption means building+owning an MCP↔Hindsight shim (reintroduces the exact delivery-plumbing fragility, against a more stable backend) or changing the integration paradigm; (2) it uses an LLM for memory extraction — a cloud LLM = fleet memory leaving the LAN (fixable with local Ollama, +1 service); (3) migration cost — 1167 drawers + temporal KG + per-agent diaries don't map 1:1 to World/Experiences/Mental-Models. **Not urgent** — the healthcheck watchdog stabilized mempalace, so this is a calm, evidence-based decision, not a reactive migration. If pursued: time-boxed spike (Hindsight+Ollama on a scratch VM, minimal MCP shim, load exported memory) measuring integration effort, retrieval quality vs mempalace, and ops burden.

- [ ] **Add a CI check that validates Caddyfile syntax.** `caddy validate --config caddy/Caddyfile --adapter caddyfile` as a pre-commit or Forgejo action — catches typos before they hit the live config.

- [ ] **Add a CI check that dry-runs each patch against the latest pinned mempalace version.** Only useful once a patch exists again (none on 2026-12-13). Catches "patch broken by upstream refactor" before the Sunday auto-update halts production.

- [ ] **Re-audit tool schemas for top-level `oneOf`/`allOf`/`anyOf` after each upgrade.** `diary_write` was the only offender in 3.4.0 (2026-06-09 audit, `docs/todo-archive-2026.md`), but a future version could introduce another. The symptom is silent until an SDK sends the request, then it bricks the session — so check proactively via the out-of-band `tools/list` introspection (the schema is generated, so a source grep misses it). Recipe in `/opt/standards/DEBUGGING.md`. Good candidate to fold into the patch-dry-run CI check above.

## Setup gaps (low priority)

- [ ] **The `mempalace` user / ZFS dataset / venv install steps live in `/opt/standards/ENVIRONMENT.md`, not in this repo.** Bare-metal restore documents the clone-and-cp flow but a future "set up mempalace on a brand-new host" runbook could live here as `docs/bootstrap.md`. Decide whether to import or keep cross-referenced.
