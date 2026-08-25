import type { ConnectionsPayload } from '@/components/connections/types'
import { deleteRequest, fetchSWR } from '@/utils/api'
import type { DatabaseKind, Result } from '@/utils/types'

type TempScenario = 'default' | 'single' | 'empty' | 'degraded'

const TEMP_SCENARIO: TempScenario = 'default'

type TempApiConnection = ConnectionsPayload['data'][number]

const killedConnectionIds = new Set<string>()
const canceledQueryIds = new Set<string>()
const endedTransactionIds = new Set<string>()

const POSTGRES_ROWS: TempApiConnection[] = [
  {
    pid: 4821,
    instance: 'eagle-main-primary-0',
    state: 'idle in transaction',
    usename: 'app_rw',
    client_addr: '10.0.14.22',
    duration_ms: 754_000,
    query_text: "UPDATE invoices SET status = 'paid', paid_at = now() WHERE id = 48213",
    connection_id: '4821',
    transaction_id: '748291',
    query_id: null,
    blocked_by: [],
    wait_event: 'ClientRead',
    wait_event_type: 'Client',
    application_name: 'rails-web'
  },
  {
    pid: 5102,
    instance: 'eagle-main-primary-0',
    state: 'active',
    usename: 'app_rw',
    client_addr: '10.0.14.31',
    duration_ms: 41_000,
    query_text: "UPDATE invoices SET status = 'refunded', refunded_at = now() WHERE id = 48213",
    connection_id: '5102',
    transaction_id: '748302',
    query_id: '4207129380174421',
    blocked_by: [4821],
    wait_event: 'transactionid',
    wait_event_type: 'Lock',
    application_name: 'rails-web'
  },
  {
    pid: 5217,
    instance: 'eagle-main-primary-0',
    state: 'active',
    usename: 'app_rw',
    client_addr: '10.0.15.8',
    duration_ms: 12_000,
    query_text: 'SELECT * FROM invoices WHERE id = 48213 FOR UPDATE',
    connection_id: '5217',
    transaction_id: '748305',
    query_id: '5583910472633148',
    blocked_by: [4821],
    wait_event: 'transactionid',
    wait_event_type: 'Lock',
    application_name: 'sidekiq'
  },
  {
    pid: 7454,
    instance: 'eagle-main-primary-0',
    state: 'active',
    usename: 'app_rw',
    client_addr: '10.0.14.31',
    duration_ms: 300,
    query_text: 'INSERT INTO events (kind, payload, created_at) VALUES ($1, $2, now())',
    connection_id: '7454',
    transaction_id: '748310',
    query_id: '3391827365512930',
    blocked_by: [],
    wait_event: null,
    wait_event_type: null,
    application_name: 'rails-web'
  },
  {
    pid: 6001,
    instance: 'eagle-main-primary-0',
    state: 'active',
    usename: 'postgres',
    client_addr: null,
    duration_ms: 1_262_000,
    query_text: 'autovacuum: VACUUM ANALYZE public.events',
    connection_id: '6001',
    transaction_id: null,
    query_id: null,
    blocked_by: [],
    wait_event: 'DataFileRead',
    wait_event_type: 'IO',
    application_name: ''
  },
  {
    pid: 2201,
    instance: 'eagle-main-primary-0',
    state: 'idle',
    usename: 'app_rw',
    client_addr: '10.0.14.22',
    duration_ms: 10_803_000,
    query_text: 'COMMIT',
    connection_id: '2201',
    transaction_id: null,
    query_id: null,
    blocked_by: [],
    wait_event: 'ClientRead',
    wait_event_type: 'Client',
    application_name: 'rails-web'
  },
  {
    pid: 2202,
    instance: 'eagle-main-primary-0',
    state: 'idle',
    usename: 'app_rw',
    client_addr: '10.0.14.23',
    duration_ms: 7_421_000,
    query_text: 'SELECT "users".* FROM "users" WHERE "users"."id" = $1 LIMIT $2',
    connection_id: '2202',
    transaction_id: null,
    query_id: null,
    blocked_by: [],
    wait_event: 'ClientRead',
    wait_event_type: 'Client',
    application_name: 'rails-web'
  },
  {
    pid: 2203,
    instance: 'eagle-main-primary-0',
    state: 'idle',
    usename: 'app_rw',
    client_addr: '10.0.15.8',
    duration_ms: 15_240_000,
    query_text: 'SELECT pg_advisory_unlock(881122)',
    connection_id: '2203',
    transaction_id: null,
    query_id: null,
    blocked_by: [],
    wait_event: 'ClientRead',
    wait_event_type: 'Client',
    application_name: 'sidekiq'
  },
  {
    pid: 3120,
    instance: 'eagle-main-replica-0',
    state: 'active',
    usename: 'app_ro',
    client_addr: '10.0.22.5',
    duration_ms: 341_000,
    query_text:
      "SELECT date_trunc('day', o.created_at) AS day, c.plan, count(*) AS orders, sum(o.total_cents) / 100.0 AS revenue FROM orders o JOIN customers c ON c.id = o.customer_id WHERE o.created_at >= now() - interval '90 days' GROUP BY 1, 2 ORDER BY 1 DESC",
    connection_id: '3120',
    transaction_id: null,
    query_id: '8232735434829366922',
    blocked_by: [],
    wait_event: 'DataFileRead',
    wait_event_type: 'IO',
    application_name: 'metabase'
  },
  {
    pid: 3244,
    instance: 'eagle-main-replica-0',
    state: 'idle',
    usename: 'app_ro',
    client_addr: '10.0.22.5',
    duration_ms: 2_150_000,
    query_text: "SELECT count(*) FROM orders WHERE status = 'pending'",
    connection_id: '3244',
    transaction_id: null,
    query_id: null,
    blocked_by: [],
    wait_event: 'ClientRead',
    wait_event_type: 'Client',
    application_name: 'metabase'
  },
  {
    pid: 2887,
    instance: 'eagle-main-replica-1',
    state: 'active',
    usename: 'app_ro',
    client_addr: '10.0.23.14',
    duration_ms: 4_100,
    query_text: "SELECT count(*) FROM events WHERE created_at > now() - interval '1 hour'",
    connection_id: '2887',
    transaction_id: null,
    query_id: '7719203847561023',
    blocked_by: [],
    wait_event: null,
    wait_event_type: null,
    application_name: 'grafana'
  },
  {
    pid: 2930,
    instance: 'eagle-main-replica-1',
    state: 'idle',
    usename: 'app_ro',
    client_addr: '10.0.23.14',
    duration_ms: 9_812_000,
    query_text: 'SELECT 1',
    connection_id: '2930',
    transaction_id: null,
    query_id: null,
    blocked_by: [],
    wait_event: 'ClientRead',
    wait_event_type: 'Client',
    application_name: 'grafana'
  }
]

const VITESS_ROWS: TempApiConnection[] = [
  {
    pid: 30412,
    instance: 'us-east-1a-0790125915',
    state: 'Query',
    usename: 'vt_app',
    client_addr: '10.0.8.14:53210',
    duration_ms: 8_400,
    query_text: 'SELECT * FROM orders WHERE customer_id = 88123 ORDER BY created_at DESC LIMIT 50',
    connection_id: '30412',
    query_id: '30412'
  },
  {
    pid: 30398,
    instance: 'us-east-1a-0790125915',
    state: 'Query',
    usename: 'vt_app',
    client_addr: '10.0.8.14:53198',
    duration_ms: 341_000,
    query_text:
      'SELECT o.id, o.total_cents, c.email, c.plan FROM orders o JOIN customers c ON c.id = o.customer_id WHERE o.created_at >= NOW() - INTERVAL 90 DAY ORDER BY o.created_at DESC',
    connection_id: '30398',
    query_id: '30398'
  },
  {
    pid: 30500,
    instance: 'us-east-1b-1442671583',
    state: 'Query',
    usename: 'vt_app',
    client_addr: '10.0.9.2:60112',
    duration_ms: 1_200,
    query_text: 'UPDATE carts SET updated_at = NOW() WHERE id = 3312',
    connection_id: '30500',
    query_id: '30500'
  },
  {
    pid: 29876,
    instance: 'us-east-1a-0790125915',
    state: 'Execute',
    usename: 'vt_app',
    client_addr: '10.0.8.15:51023',
    duration_ms: 2_300,
    query_text: 'INSERT INTO events (kind, payload, created_at) VALUES (?, ?, NOW())',
    connection_id: '29876',
    query_id: null
  },
  {
    pid: 30110,
    instance: 'us-east-1a-0790125915',
    state: 'Sleep',
    usename: 'vt_app',
    client_addr: '10.0.8.14:52011',
    duration_ms: 903_000,
    query_text: null,
    connection_id: '30110',
    query_id: null
  },
  {
    pid: 30111,
    instance: 'us-east-1b-1442671583',
    state: 'Sleep',
    usename: 'vt_app',
    client_addr: '10.0.9.2:59870',
    duration_ms: 122_000,
    query_text: null,
    connection_id: '30111',
    query_id: null
  },
  {
    pid: 28541,
    instance: 'us-east-1a-0790125915',
    state: 'Binlog Dump',
    usename: 'vt_repl',
    client_addr: '10.0.8.30:44210',
    duration_ms: 86_522_000,
    query_text: null,
    connection_id: '28541',
    query_id: null
  }
]

export async function tempConnectionsFetch(url: string, databaseKind: DatabaseKind): Promise<ConnectionsPayload> {
  if (process.env.NODE_ENV !== 'development') return fetchSWR<ConnectionsPayload>(url)
  await delay(400)
  return databaseKind === 'mysql' ? mysqlPayload(url) : postgresPayload()
}

export async function tempConnectionAction(actionUrl: string): Promise<Result<true>> {
  if (process.env.NODE_ENV !== 'development') return deleteRequest(actionUrl)
  await delay(600)
  applyAction(actionUrl)
  return { ok: true }
}

function postgresPayload(): ConnectionsPayload {
  return {
    database_kind: 'postgresql',
    captured_at: new Date().toISOString(),
    instances: postgresInstances(),
    data: withActionsApplied(postgresRows())
  }
}

function mysqlPayload(url: string): ConnectionsPayload {
  const params = new URL(url).searchParams
  return {
    database_kind: 'mysql',
    captured_at: new Date().toISOString(),
    instances: [],
    topology: {
      keyspace: params.get('keyspace') ?? 'main',
      shard: params.get('shard') ?? '-',
      tablet: 'us-east-1a-0790125915'
    },
    data: withActionsApplied(vitessRows())
  }
}

function postgresInstances(): ConnectionsPayload['instances'] {
  const instances: ConnectionsPayload['instances'] = [
    { id: 'eagle-main-primary-0', role: 'primary', error: null },
    { id: 'eagle-main-replica-0', role: 'replica', error: null },
    { id: 'eagle-main-replica-1', role: 'replica', error: null }
  ]
  if (TEMP_SCENARIO !== 'degraded') return instances
  return instances.map((instance) =>
    instance.id === 'eagle-main-replica-1' ? { ...instance, error: 'connection refused (10.0.3.41:5432)' } : instance
  )
}

function postgresRows(): TempApiConnection[] {
  switch (TEMP_SCENARIO) {
    case 'empty':
      return []
    case 'single':
      return POSTGRES_ROWS.filter((row) => row.pid === 3120)
    case 'degraded':
      return POSTGRES_ROWS.filter((row) => row.instance !== 'eagle-main-replica-1')
    case 'default':
      return POSTGRES_ROWS
  }
}

function vitessRows(): TempApiConnection[] {
  switch (TEMP_SCENARIO) {
    case 'empty':
      return []
    case 'single':
      return VITESS_ROWS.filter((row) => row.pid === 30412)
    case 'degraded':
    case 'default':
      return VITESS_ROWS
  }
}

function withActionsApplied(rows: TempApiConnection[]): TempApiConnection[] {
  const endedPids = rows
    .filter((row) => !!row.transaction_id && endedTransactionIds.has(row.transaction_id))
    .map((row) => row.pid)

  return rows
    .filter((row) => !(row.connection_id && killedConnectionIds.has(row.connection_id)))
    .map((row) => rowAfterActions(row, endedPids))
}

function rowAfterActions(row: TempApiConnection, endedPids: number[]): TempApiConnection {
  const canceled = !!row.query_id && canceledQueryIds.has(row.query_id)
  const ended = !!row.transaction_id && endedTransactionIds.has(row.transaction_id)
  if (canceled || ended) {
    return {
      ...row,
      state: 'idle',
      duration_ms: 1_500,
      blocked_by: [],
      wait_event: 'ClientRead',
      wait_event_type: 'Client',
      transaction_id: ended ? null : row.transaction_id,
      query_id: null
    }
  }

  const blockedBy = row.blocked_by ?? []
  const remaining = blockedBy.filter((pid) => !endedPids.includes(pid))
  if (remaining.length === blockedBy.length) return row
  if (remaining.length > 0) return { ...row, blocked_by: remaining }
  return { ...row, blocked_by: [], wait_event: null, wait_event_type: null }
}

function applyAction(actionUrl: string) {
  const segments = new URL(actionUrl).pathname.split('/')
  const id = decodeURIComponent(segments.at(-1) ?? '')
  const kind = segments.at(-2)
  if (kind === 'connection') killedConnectionIds.add(id)
  if (kind === 'query') canceledQueryIds.add(id)
  if (kind === 'transaction') endedTransactionIds.add(id)
}

function delay(ms: number): Promise<void> {
  return new Promise((resolve) => setTimeout(resolve, ms))
}
