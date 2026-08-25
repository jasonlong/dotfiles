# Connections page shim

Fakes the connections list API for `pages/[org]/[db]/[branch]/connections.tsx` so the page renders locally without the Flipper flag, the api-bb processlist mock, or seed data.

## Restore

```bash
cp .agents/shims/connections/temp-connections.ts utils/
git apply .agents/shims/connections/wiring.patch
```

## View

`http://app.pscaledev.com:3001/<org>/<db>/<branch>/connections`

Postgres databases get the Postgres payload (3 instances, blocked-by chain on pid 4821, autovacuum, idle rows); MySQL databases get the Vitess payload with topology read from the URL params.

## Scenarios

Edit `TEMP_SCENARIO` at the top of `utils/temp-connections.ts`: `'default' | 'single' | 'empty' | 'degraded'` (degraded marks `eagle-main-replica-1` unreachable).

Kill connection / cancel query / end transaction actions are stubbed with a 600ms delay and mutate module state, so acting on a row updates the table on the next poll — ending pid 4821's transaction unblocks pids 5102 and 5217.

## Prerequisites

None beyond the dev server. The shim is guarded by `NODE_ENV === 'development'` and falls through to the real fetch/delete otherwise.

Archived 2026-08-25 from branch `better-side-panel-animation` (PR #8575, merged).
