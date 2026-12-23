# ARTEX — Verisign Bug Bounty Ops

Static deployment of the [ARTEX](https://github.com/BaaRai/ARTEX) web UI
(`NEXT_PUBLIC_MOCK=1 NEXT_EXPORT=1` build) — mock mode: the UI runs against
fixture data, no backend.

- Engagement: Verisign Bug Bounty (Bugcrowd) — nondisclosure program.
- Scope + task-gate provisioning lives in the operator workspace
  (`recon/verisign/`): brief.md, scope-map.json, artex-task-scope.sh
  (POSTs operator-approved `task_scope` rows via `POST /api/tasks/{id}/scope`).
