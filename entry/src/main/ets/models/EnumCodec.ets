import {
  ComparisonOperator,
  DeviceStatus,
  DeviceType,
  EventSeverity,
  EventStatus,
  EventType,
  LogCategory,
  LogSource,
  MetricKey,
  RuleAction,
  RunMode
} from './Enums';

export function parseDeviceType(value: string): DeviceType {
  switch (value) {
    case DeviceType.GENERATOR:
      return DeviceType.GENERATOR;
    case DeviceType.WATER_PURIFIER:
      return DeviceType.WATER_PURIFIER;
    case DeviceType.AIR_CIRCULATOR:
      return DeviceType.AIR_CIRCULATOR;
    case DeviceType.REFRIGERATOR:
      return DeviceType.REFRIGERATOR;
    case DeviceType.HEATER:
      return DeviceType.HEATER;
    case DeviceType.LIGHTING:
      return DeviceType.LIGHTING;
    case DeviceType.HYDROPONICS:
      return DeviceType.HYDROPONICS;
    case DeviceType.DEFENSE:
      return DeviceType.DEFENSE;
    default:
      return DeviceType.UNKNOWN;
  }
}

export function parseDeviceStatus(value: string): DeviceStatus {
  switch (value) {
    case DeviceStatus.RUNNING:
      return DeviceStatus.RUNNING;
    case DeviceStatus.IDLE:
      return DeviceStatus.IDLE;
    case DeviceStatus.FAULT:
      return DeviceStatus.FAULT;
    case DeviceStatus.OFFLINE:
      return DeviceStatus.OFFLINE;
    default:
      return DeviceStatus.UNKNOWN;
  }
}

export function parseRunMode(value: string): RunMode {
  switch (value) {
    case RunMode.ECO:
      return RunMode.ECO;
    case RunMode.NORMAL:
      return RunMode.NORMAL;
    case RunMode.EMERGENCY:
      return RunMode.EMERGENCY;
    default:
      return RunMode.UNKNOWN;
  }
}

export function parseMetricKey(value: string): MetricKey {
  switch (value) {
    case MetricKey.TEMPERATURE:
      return MetricKey.TEMPERATURE;
    case MetricKey.HUMIDITY:
      return MetricKey.HUMIDITY;
    case MetricKey.OXYGEN:
      return MetricKey.OXYGEN;
    case MetricKey.CO2:
      return MetricKey.CO2;
    case MetricKey.SOIL_MOISTURE:
      return MetricKey.SOIL_MOISTURE;
    case MetricKey.POWER:
      return MetricKey.POWER;
    case MetricKey.WATER:
      return MetricKey.WATER;
    case MetricKey.FOOD:
      return MetricKey.FOOD;
    case MetricKey.FUEL:
      return MetricKey.FUEL;
    default:
      return MetricKey.UNKNOWN;
  }
}

export function parseComparisonOperator(value: string): ComparisonOperator {
  switch (value) {
    case ComparisonOperator.GT:
      return ComparisonOperator.GT;
    case ComparisonOperator.GTE:
      return ComparisonOperator.GTE;
    case ComparisonOperator.LT:
      return ComparisonOperator.LT;
    case ComparisonOperator.LTE:
      return ComparisonOperator.LTE;
    case ComparisonOperator.EQ:
      return ComparisonOperator.EQ;
    default:
      return ComparisonOperator.UNKNOWN;
  }
}

export function parseRuleAction(value: string): RuleAction {
  switch (value) {
    case RuleAction.TURN_ON:
      return RuleAction.TURN_ON;
    case RuleAction.TURN_OFF:
      return RuleAction.TURN_OFF;
    default:
      return RuleAction.UNKNOWN;
  }
}

export function parseEventType(value: string): EventType {
  switch (value) {
    case EventType.GENERATOR_FAILURE:
      return EventType.GENERATOR_FAILURE;
    case EventType.WATER_SYSTEM_FAILURE:
      return EventType.WATER_SYSTEM_FAILURE;
    case EventType.AIR_CIRCULATION_FAILURE:
      return EventType.AIR_CIRCULATION_FAILURE;
    case EventType.PIPE_LEAK:
      return EventType.PIPE_LEAK;
    case EventType.TEMPERATURE_CONTROL_FAILURE:
      return EventType.TEMPERATURE_CONTROL_FAILURE;
    case EventType.ENERGY_CRISIS:
      return EventType.ENERGY_CRISIS;
    case EventType.EXTERNAL_IMPACT:
      return EventType.EXTERNAL_IMPACT;
    case EventType.ENVIRONMENT_ANOMALY:
      return EventType.ENVIRONMENT_ANOMALY;
    case EventType.RESOURCE_SHORTAGE:
      return EventType.RESOURCE_SHORTAGE;
    case EventType.DEVICE_FAULT:
      return EventType.DEVICE_FAULT;
    case EventType.DRILL:
      return EventType.DRILL;
    default:
      return EventType.UNKNOWN;
  }
}

export function parseEventSeverity(value: string): EventSeverity {
  switch (value) {
    case EventSeverity.INFO:
      return EventSeverity.INFO;
    case EventSeverity.WARNING:
      return EventSeverity.WARNING;
    case EventSeverity.CRITICAL:
      return EventSeverity.CRITICAL;
    default:
      return EventSeverity.UNKNOWN;
  }
}

export function parseEventStatus(value: string): EventStatus {
  switch (value) {
    case EventStatus.ACTIVE:
      return EventStatus.ACTIVE;
    case EventStatus.RESOLVED:
      return EventStatus.RESOLVED;
    default:
      return EventStatus.UNKNOWN;
  }
}

export function parseLogCategory(value: string): LogCategory {
  switch (value) {
    case LogCategory.SYSTEM:
      return LogCategory.SYSTEM;
    case LogCategory.DATABASE:
      return LogCategory.DATABASE;
    case LogCategory.DEVICE:
      return LogCategory.DEVICE;
    case LogCategory.AUTOMATION:
      return LogCategory.AUTOMATION;
    case LogCategory.EVENT:
      return LogCategory.EVENT;
    case LogCategory.RESOURCE:
      return LogCategory.RESOURCE;
    case LogCategory.ENVIRONMENT:
      return LogCategory.ENVIRONMENT;
    case LogCategory.SETTINGS:
      return LogCategory.SETTINGS;
    default:
      return LogCategory.UNKNOWN;
  }
}

export function parseLogSource(value: string): LogSource {
  switch (value) {
    case LogSource.SIMULATION:
      return LogSource.SIMULATION;
    case LogSource.OPERATION:
      return LogSource.OPERATION;
    default:
      return LogSource.UNKNOWN;
  }
}
