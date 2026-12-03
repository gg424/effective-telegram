export enum DeviceType {
  GENERATOR = 'generator',
  WATER_PURIFIER = 'water_purifier',
  AIR_CIRCULATOR = 'air_circulator',
  REFRIGERATOR = 'refrigerator',
  HEATER = 'heater',
  LIGHTING = 'lighting',
  HYDROPONICS = 'hydroponics',
  DEFENSE = 'defense',
  UNKNOWN = 'unknown'
}

export enum DeviceStatus {
  RUNNING = 'running',
  IDLE = 'idle',
  FAULT = 'fault',
  OFFLINE = 'offline',
  UNKNOWN = 'unknown'
}

export enum RunMode {
  ECO = 'eco',
  NORMAL = 'normal',
  EMERGENCY = 'emergency',
  UNKNOWN = 'unknown'
}

export enum MetricKey {
  TEMPERATURE = 'temperature',
  HUMIDITY = 'humidity',
  OXYGEN = 'oxygen',
  CO2 = 'co2',
  SOIL_MOISTURE = 'soil_moisture',
  POWER = 'power',
  WATER = 'water',
  FOOD = 'food',
  FUEL = 'fuel',
  UNKNOWN = 'unknown'
}

export enum ComparisonOperator {
  GT = 'gt',
  GTE = 'gte',
  LT = 'lt',
  LTE = 'lte',
  EQ = 'eq',
  UNKNOWN = 'unknown'
}

export enum RuleAction {
  TURN_ON = 'turn_on',
  TURN_OFF = 'turn_off',
  UNKNOWN = 'unknown'
}

export enum EventType {
  GENERATOR_FAILURE = 'generator_failure',
  WATER_SYSTEM_FAILURE = 'water_system_failure',
  AIR_CIRCULATION_FAILURE = 'air_circulation_failure',
  PIPE_LEAK = 'pipe_leak',
  TEMPERATURE_CONTROL_FAILURE = 'temperature_control_failure',
  ENERGY_CRISIS = 'energy_crisis',
  EXTERNAL_IMPACT = 'external_impact',
  ENVIRONMENT_ANOMALY = 'environment_anomaly',
  RESOURCE_SHORTAGE = 'resource_shortage',
  DEVICE_FAULT = 'device_fault',
  DRILL = 'drill',
  UNKNOWN = 'unknown'
}

export enum EventSeverity {
  INFO = 'info',
  WARNING = 'warning',
  CRITICAL = 'critical',
  UNKNOWN = 'unknown'
}

export enum EventStatus {
  ACTIVE = 'active',
  RESOLVED = 'resolved',
  UNKNOWN = 'unknown'
}

export enum SurvivalLevel {
  STABLE = 'stable',
  ALERT = 'alert',
  DANGER = 'danger',
  CRITICAL = 'critical',
  UNKNOWN = 'unknown'
}

export enum RiskLevel {
  LOW = 'low',
  MODERATE = 'moderate',
  HIGH = 'high',
  CRITICAL = 'critical',
  UNKNOWN = 'unknown'
}

export enum DiagnosisCategory {
  DEVICE = 'device',
  RESOURCE = 'resource',
  ENVIRONMENT = 'environment',
  PROTECTION = 'protection',
  AUTOMATION = 'automation',
  UNKNOWN = 'unknown'
}

export enum LogSource {
  SIMULATION = 'simulation',
  OPERATION = 'operation',
  UNKNOWN = 'unknown'
}

export enum EnvironmentPreset {
  NORMAL = 'normal',
  HEAT = 'heat',
  LOW_OXYGEN = 'low_oxygen',
  HUMID = 'humid',
  UNKNOWN = 'unknown'
}

export enum LogCategory {
  SYSTEM = 'system',
  DATABASE = 'database',
  DEVICE = 'device',
  AUTOMATION = 'automation',
  EVENT = 'event',
  RESOURCE = 'resource',
  ENVIRONMENT = 'environment',
  SETTINGS = 'settings',
  UNKNOWN = 'unknown'
}
