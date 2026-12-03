import { AppConstants, AppLimits } from '../common/constants/AppConstants';
import { AutomationRule } from '../models/AutomationRule';
import { BaseConfig } from '../models/BaseConfig';
import { Device } from '../models/Device';
import { DisasterEvent } from '../models/DisasterEvent';
import {
  ComparisonOperator,
  DeviceStatus,
  DeviceType,
  EventSeverity,
  EventStatus,
  EventType,
  MetricKey,
  RuleAction,
  RunMode
} from '../models/Enums';
import { EnvironmentState } from '../models/EnvironmentState';
import { ResourceState } from '../models/ResourceState';

export interface MockDataBundle {
  devices: Device[];
  environment: EnvironmentState;
  resources: ResourceState;
  rules: AutomationRule[];
  events: DisasterEvent[];
  baseConfig: BaseConfig;
}

export function createMockDevices(): Device[] {
  const now: number = Date.now();
  return [
    {
      id: 'gen-01',
      name: '主发电机',
      type: DeviceType.GENERATOR,
      enabled: true,
      powerDrawWatts: 120,
      powerOutputWatts: 3200,
      health: 94,
      status: DeviceStatus.RUNNING,
      faultCode: '',
      runtimeSeconds: 128400,
      lastUpdatedAt: now
    },
    {
      id: 'water-01',
      name: '净水系统',
      type: DeviceType.WATER_PURIFIER,
      enabled: true,
      powerDrawWatts: 480,
      powerOutputWatts: 0,
      health: 90,
      status: DeviceStatus.RUNNING,
      faultCode: '',
      runtimeSeconds: 96300,
      lastUpdatedAt: now
    },
    {
      id: 'air-01',
      name: '空气循环',
      type: DeviceType.AIR_CIRCULATOR,
      enabled: true,
      powerDrawWatts: 350,
      powerOutputWatts: 0,
      health: 88,
      status: DeviceStatus.RUNNING,
      faultCode: '',
      runtimeSeconds: 154800,
      lastUpdatedAt: now
    },
    {
      id: 'cool-01',
      name: '冷藏舱',
      type: DeviceType.REFRIGERATOR,
      enabled: true,
      powerDrawWatts: 620,
      powerOutputWatts: 0,
      health: 85,
      status: DeviceStatus.RUNNING,
      faultCode: '',
      runtimeSeconds: 88200,
      lastUpdatedAt: now
    },
    {
      id: 'heat-01',
      name: '供暖装置',
      type: DeviceType.HEATER,
      enabled: false,
      powerDrawWatts: 900,
      powerOutputWatts: 0,
      health: 72,
      status: DeviceStatus.FAULT,
      faultCode: 'E-04 点火器异常',
      runtimeSeconds: 18600,
      lastUpdatedAt: now
    },
    {
      id: 'light-01',
      name: '舱内照明',
      type: DeviceType.LIGHTING,
      enabled: true,
      powerDrawWatts: 180,
      powerOutputWatts: 0,
      health: 98,
      status: DeviceStatus.RUNNING,
      faultCode: '',
      runtimeSeconds: 232200,
      lastUpdatedAt: now
    },
    {
      id: 'hydro-01',
      name: '水培农场',
      type: DeviceType.HYDROPONICS,
      enabled: true,
      powerDrawWatts: 420,
      powerOutputWatts: 0,
      health: 87,
      status: DeviceStatus.RUNNING,
      faultCode: '',
      runtimeSeconds: 74500,
      lastUpdatedAt: now
    },
    {
      id: 'defense-01',
      name: '防御系统',
      type: DeviceType.DEFENSE,
      enabled: true,
      powerDrawWatts: 560,
      powerOutputWatts: 0,
      health: 92,
      status: DeviceStatus.RUNNING,
      faultCode: '',
      runtimeSeconds: 321000,
      lastUpdatedAt: now
    }
  ];
}

export function createMockEnvironment(): EnvironmentState {
  return {
    temperature: 22.6,
    humidity: 47,
    oxygen: 20.7,
    co2: 430,
    soilMoisture: 58,
    updatedAt: Date.now()
  };
}

export function createMockResources(): ResourceState {
  return {
    power: 68,
    powerCapacity: AppLimits.POWER_MAX,
    water: 320,
    waterCapacity: AppLimits.WATER_MAX,
    food: 180,
    foodCapacity: AppLimits.FOOD_MAX,
    fuel: 120,
    fuelCapacity: AppLimits.FUEL_MAX,
    updatedAt: Date.now()
  };
}

export function createMockRules(): AutomationRule[] {
  const now: number = Date.now();
  return [
    {
      id: 'rule-oxygen-low',
      name: '氧气过低启动空气循环',
      metric: MetricKey.OXYGEN,
      compareOperator: ComparisonOperator.LT,
      threshold: 19.5,
      targetDeviceId: 'air-01',
      ruleAction: RuleAction.TURN_ON,
      priority: 1,
      cooldownSeconds: 60,
      enabled: true,
      lastTriggeredAt: 0,
      triggerCount: 0,
      createdAt: now - 3 * 24 * 60 * 60 * 1000
    },
    {
      id: 'rule-temp-high',
      name: '温度过高启动冷藏舱',
      metric: MetricKey.TEMPERATURE,
      compareOperator: ComparisonOperator.GT,
      threshold: 28,
      targetDeviceId: 'cool-01',
      ruleAction: RuleAction.TURN_ON,
      priority: 2,
      cooldownSeconds: 120,
      enabled: true,
      lastTriggeredAt: 0,
      triggerCount: 0,
      createdAt: now - 3 * 24 * 60 * 60 * 1000
    },
    {
      id: 'rule-co2-high',
      name: '二氧化碳过高加强通风',
      metric: MetricKey.CO2,
      compareOperator: ComparisonOperator.GT,
      threshold: 1200,
      targetDeviceId: 'air-01',
      ruleAction: RuleAction.TURN_ON,
      priority: 3,
      cooldownSeconds: 180,
      enabled: true,
      lastTriggeredAt: 0,
      triggerCount: 0,
      createdAt: now - 2 * 24 * 60 * 60 * 1000
    },
    {
      id: 'rule-power-low',
      name: '电力不足关闭水培农场',
      metric: MetricKey.POWER,
      compareOperator: ComparisonOperator.LT,
      threshold: 20,
      targetDeviceId: 'hydro-01',
      ruleAction: RuleAction.TURN_OFF,
      priority: 4,
      cooldownSeconds: 300,
      enabled: true,
      lastTriggeredAt: 0,
      triggerCount: 0,
      createdAt: now - 2 * 24 * 60 * 60 * 1000
    }
  ];
}

export function createMockEvents(): DisasterEvent[] {
  const now: number = Date.now();
  return [
    {
      id: 'evt-001',
      type: EventType.EXTERNAL_IMPACT,
      title: '外部沙暴逼近',
      description: '基地外围能见度下降，防御系统已进入警戒状态。',
      severity: EventSeverity.WARNING,
      status: EventStatus.ACTIVE,
      startedAt: now - 60 * 60 * 1000,
      resolvedAt: 0,
      affectedDeviceId: 'defense-01',
      resolution: ''
    },
    {
      id: 'evt-002',
      type: EventType.PIPE_LEAK,
      title: 'B 区管道渗漏',
      description: '净水系统检测到流量异常，维修后已恢复。',
      severity: EventSeverity.INFO,
      status: EventStatus.RESOLVED,
      startedAt: now - 24 * 60 * 60 * 1000,
      resolvedAt: now - 23 * 60 * 60 * 1000,
      affectedDeviceId: 'water-01',
      resolution: '维修人员已封堵漏点并更换密封圈'
    }
  ];
}

export function createMockBaseConfig(): BaseConfig {
  return {
    baseName: AppConstants.DEFAULT_BASE_NAME,
    runMode: RunMode.NORMAL,
    simulationSpeed: 1,
    automationEnabled: true,
    notificationsEnabled: true
  };
}

export function createMockDataBundle(): MockDataBundle {
  return {
    devices: createMockDevices(),
    environment: createMockEnvironment(),
    resources: createMockResources(),
    rules: createMockRules(),
    events: createMockEvents(),
    baseConfig: createMockBaseConfig()
  };
}
