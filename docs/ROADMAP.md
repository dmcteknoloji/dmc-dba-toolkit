# Roadmap

A toolkit that doesn't ship is a toolkit that doesn't matter. Versions below are intentionally small so each one ships.

---

## v2.0 — All four engines ✅

Released 2026-04-01.

- **24 read-only diagnostic scripts** — 6 per engine (SQL Server, PostgreSQL, MySQL, MongoDB).
- Standard header convention with optional `Inspired by`, `Maintainer`, `Last updated` fields.
- Compatibility matrix expanded to four engines and their managed-cloud variants.
- CI: header validator (with `.js` support) + `sqlfluff` lint + Markdown link check.
- Sources policy formalised — public vendor docs only, attribution mandatory.

---

## v2.1 — Depth pack + monitoring tier ✅

Released 2026-05-01. **+19 scripts, 43 total.**

- SQL Server +6: sysadmin-audit, tde-status, orphaned-users, error-log-last-24h, backup-chain-health, ag-status.
- PostgreSQL +3: unused-indexes, role-audit, connection-pressure.
- MySQL +3: unused-indexes, user-audit, io-and-buffer-pool.
- MongoDB +3: balancer-status, chunk-distribution, user-audit.
- Monitoring tier: one `health-snapshot` per engine (cron-friendly snapshot scripts).
- Bilingual format (EN + TR) on the explanatory blocks.
- Sentinel DB 360 bridge — README explains where the toolkit ends and continuous monitoring begins.

---

## v2.2 to v2.7 ✅

Details in [`CHANGELOG.md`](../CHANGELOG.md).

- **v2.2** (2026-05-01): continuous monitoring snapshot suite, Spanish, German and Japanese READMEs, monitoring guide.
- **v2.3** (2026-05-01): skill levels, learning paths, first expert-tier scripts.
- **v2.4** (2026-05-01): Turkish summaries on the older scripts.
- **v2.5** (2026-05-01): more expert-tier scripts and the honor roll.
- **v2.6** (2026-05-01): Grafana dashboard examples and Dependabot.
- **v2.7.0** (2026-06-12): one-command runner, execution tests on four engines, `maintenance` category, PostgreSQL and MySQL security scripts, searchable catalogue. **You are here.** **81 scripts.**

---

## v2.8 — JSON output (planned)

- A `--json` mode for the monitoring scripts that emits structured rows, suitable for TSDBs and dashboards.
- A reference Parquet exporter (`scripts/export_to_parquet.py`, not written yet).

---

## v3.0 — Runbooks per symptom (planned)

- Markdown runbooks shipped under `runbooks/`, each one symptom-first ("CPU pegged at 100%", "Replica falling behind", "Bloat eating the disk").
- Each runbook references the relevant toolkit scripts at each step, in order.
- A reader on a phone, at 2 AM, can follow a runbook end-to-end.

---

## Backlog, not scheduled

- SQL Server: replication-lag (log shipping + AG), tempdb-pressure deep, plan-cache-bloat, parameter-sniffing-suspects.
- PostgreSQL: index-bloat-estimate, vacuum-progress, longest-running-vacuums, autovacuum-tuning-hints.
- MySQL: deadlock-graph (parses the `SHOW ENGINE INNODB STATUS` deadlock section), max-conn-history.
- MongoDB: oplog-window-history, slow-op-distribution, balancer-history.
- Compatibility matrix as a generated artefact.

---

## What this roadmap is not

- It is not a deadline contract. Versions ship when they meet the bar.
- It is not exhaustive. PRs that fit the standards can land outside the planned packs.
- It is not closed. If you have a strong proposal for a new direction, open a discussion before opening a PR.
