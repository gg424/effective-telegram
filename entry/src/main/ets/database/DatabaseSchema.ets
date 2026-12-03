export class DatabaseSchema {
  static readonly DB_NAME: string = 'ark_survival.db';
  static readonly DB_VERSION: number = 3;
  static readonly META_SEED_KEY: string = 'seed_completed';
  static readonly META_SIM_TICK_KEY: string = 'simulation_tick';
  static readonly META_SIM_HOURS_KEY: string = 'simulation_hours';

  static readonly TABLE_META: string = 'ark_meta';
  static readonly TABLE_DEVICE: string = 'devices';
  static readonly TABLE_RULE: string = 'automation_rules';
  static readonly TABLE_EVENT: string = 'events';
  static readonly TABLE_ENVIRONMENT_HISTORY: string = 'environment_history';
  static readonly TABLE_RESOURCE_HISTORY: string = 'resource_history';
  static readonly TABLE_OPERATION_LOG: string = 'operation_logs';
  static readonly TABLE_ENERGY_RECORD: string = 'energy_records';
  static readonly TABLE_DEVICE_HISTORY: string = 'device_history';

  static readonly DEVICE_COLUMNS: string[] = [
    'id',
    'name',
    'type',
    'enabled',
    'power_draw_watts',
    'power_output_watts',
    'health',
    'status',
    'fault_code',
    'runtime_seconds',
    'last_updated_at'
  ];

  static readonly RULE_COLUMNS: string[] = [
    'id',
    'name',
    'metric',
    'compare_operator',
    'threshold',
    'target_device_id',
    'rule_action',
    'priority',
    'cooldown_seconds',
    'enabled',
    'last_triggered_at',
    'trigger_count',
    'created_at'
  ];

  static readonly EVENT_COLUMNS: string[] = [
    'id',
    'type',
    'title',
    'description',
    'severity',
    'status',
    'started_at',
    'resolved_at',
    'affected_device_id',
    'resolution'
  ];

  static readonly ENVIRONMENT_HISTORY_COLUMNS: string[] = [
    'id',
    'temperature',
    'humidity',
    'oxygen',
    'co2',
    'soil_moisture',
    'recorded_at'
  ];

  static readonly RESOURCE_HISTORY_COLUMNS: string[] = [
    'id',
    'power',
    'water',
    'food',
    'fuel',
    'recorded_at'
  ];

  static readonly OPERATION_LOG_COLUMNS: string[] = [
    'id',
    'category',
    'source',
    'message',
    'detail',
    'created_at'
  ];

  static readonly ENERGY_RECORD_COLUMNS: string[] = [
    'id',
    'produced_kwh',
    'consumed_kwh',
    'net_kwh',
    'battery_level',
    'recorded_at'
  ];

  static readonly DEVICE_HISTORY_COLUMNS: string[] = [
    'id',
    'device_id',
    'device_name',
    'status',
    'enabled',
    'health',
    'fault_code',
    'runtime_seconds',
    'reason',
    'recorded_at'
  ];

  static readonly CREATE_STATEMENTS: string[] = [
    `CREATE TABLE IF NOT EXISTS ark_meta (
      key TEXT PRIMARY KEY NOT NULL,
      value TEXT NOT NULL
    )`,
    `CREATE TABLE IF NOT EXISTS devices (
      id TEXT PRIMARY KEY NOT NULL,
      name TEXT NOT NULL,
      type TEXT NOT NULL,
      enabled INTEGER NOT NULL DEFAULT 0,
      power_draw_watts REAL NOT NULL DEFAULT 0,
      power_output_watts REAL NOT NULL DEFAULT 0,
      health REAL NOT NULL DEFAULT 100,
      status TEXT NOT NULL DEFAULT 'offline',
      fault_code TEXT NOT NULL DEFAULT '',
      runtime_seconds INTEGER NOT NULL DEFAULT 0,
      last_updated_at INTEGER NOT NULL DEFAULT 0
    )`,
    `CREATE TABLE IF NOT EXISTS automation_rules (
      id TEXT PRIMARY KEY NOT NULL,
      name TEXT NOT NULL,
      metric TEXT NOT NULL,
      compare_operator TEXT NOT NULL,
      threshold REAL NOT NULL,
      target_device_id TEXT NOT NULL,
      rule_action TEXT NOT NULL,
      priority INTEGER NOT NULL DEFAULT 3,
      cooldown_seconds INTEGER NOT NULL DEFAULT 60,
      enabled INTEGER NOT NULL DEFAULT 1,
      last_triggered_at INTEGER NOT NULL DEFAULT 0,
      trigger_count INTEGER NOT NULL DEFAULT 0,
      created_at INTEGER NOT NULL
    )`,
    `CREATE TABLE IF NOT EXISTS events (
      id TEXT PRIMARY KEY NOT NULL,
      type TEXT NOT NULL,
      title TEXT NOT NULL,
      description TEXT NOT NULL DEFAULT '',
      severity TEXT NOT NULL,
      status TEXT NOT NULL,
      started_at INTEGER NOT NULL,
      resolved_at INTEGER NOT NULL DEFAULT 0,
      affected_device_id TEXT NOT NULL DEFAULT ''
    )`,
    `CREATE TABLE IF NOT EXISTS environment_history (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      temperature REAL NOT NULL,
      humidity REAL NOT NULL,
      oxygen REAL NOT NULL,
      co2 REAL NOT NULL,
      soil_moisture REAL NOT NULL,
      recorded_at INTEGER NOT NULL
    )`,
    `CREATE TABLE IF NOT EXISTS resource_history (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      power REAL NOT NULL,
      water REAL NOT NULL,
      food REAL NOT NULL,
      fuel REAL NOT NULL,
      recorded_at INTEGER NOT NULL
    )`,
    `CREATE TABLE IF NOT EXISTS operation_logs (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      category TEXT NOT NULL,
      message TEXT NOT NULL,
      detail TEXT NOT NULL DEFAULT '',
      created_at INTEGER NOT NULL
    )`,
    `CREATE INDEX IF NOT EXISTS idx_environment_history_recorded
      ON environment_history(recorded_at DESC)`,
    `CREATE INDEX IF NOT EXISTS idx_resource_history_recorded
      ON resource_history(recorded_at DESC)`,
    `CREATE INDEX IF NOT EXISTS idx_operation_logs_created
      ON operation_logs(created_at DESC)`,
    `CREATE INDEX IF NOT EXISTS idx_rules_priority
      ON automation_rules(priority ASC)`,
    `CREATE INDEX IF NOT EXISTS idx_events_started
      ON events(started_at DESC)`
  ];

  static readonly V2_STATEMENTS: string[] = [
    `CREATE TABLE IF NOT EXISTS energy_records (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      produced_kwh REAL NOT NULL,
      consumed_kwh REAL NOT NULL,
      net_kwh REAL NOT NULL,
      battery_level REAL NOT NULL,
      recorded_at INTEGER NOT NULL
    )`,
    `CREATE INDEX IF NOT EXISTS idx_energy_records_recorded
      ON energy_records(recorded_at DESC)`
  ];

  static readonly V3_STATEMENTS: string[] = [
    `ALTER TABLE events ADD COLUMN resolution TEXT NOT NULL DEFAULT ''`,
    `ALTER TABLE operation_logs ADD COLUMN source TEXT NOT NULL DEFAULT 'operation'`,
    `CREATE TABLE IF NOT EXISTS device_history (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      device_id TEXT NOT NULL,
      device_name TEXT NOT NULL,
      status TEXT NOT NULL,
      enabled INTEGER NOT NULL DEFAULT 0,
      health REAL NOT NULL DEFAULT 0,
      fault_code TEXT NOT NULL DEFAULT '',
      runtime_seconds INTEGER NOT NULL DEFAULT 0,
      reason TEXT NOT NULL DEFAULT '',
      recorded_at INTEGER NOT NULL
    )`,
    `CREATE INDEX IF NOT EXISTS idx_device_history_device
      ON device_history(device_id, recorded_at DESC)`,
    `CREATE INDEX IF NOT EXISTS idx_device_history_recorded
      ON device_history(recorded_at DESC)`
  ];

  static migrations(): string[][] {
    return [
      DatabaseSchema.CREATE_STATEMENTS,
      DatabaseSchema.V2_STATEMENTS,
      DatabaseSchema.V3_STATEMENTS
    ];
  }
}
