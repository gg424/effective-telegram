import { AutomationRule } from '../models/AutomationRule';
import { DashboardAlert, DashboardSummary, ResourceStatus } from '../models/DashboardSummary';
import { Device } from '../models/Device';
import { DisasterEvent } from '../models/DisasterEvent';
import {
  DeviceStatus,
  DeviceType,
  EventSeverity,
  EventStatus,
  EventType,
  MetricKey,
  RiskLevel,
  SurvivalLevel
} from '../models/Enums';
import { EnvironmentState } from '../models/EnvironmentState';
import { ResourceFlow } from '../models/ResourceFlow';
import { ResourceState } from '../models/ResourceState';
import { StatisticsSummary, TrendPoint } from '../models/StatisticsSummary';
import { SurvivalAssessment } from '../models/SurvivalAssessment';
import { Formatter } from '../utils/Formatter';

interface DeviceCounts {
  total: number;
  running: number;
  idle: number;
  fault: number;
}

export class MockAnalytics {
  static buildResourceStatuses(resources: ResourceState, flow: ResourceFlow): ResourceStatus[] {
    const statuses: ResourceStatus[] = [];
    statuses.push(MockAnalytics.makeStatus(
      MetricKey.POWER,
      '电力',
      resources.power,
      resources.powerCapacity,
      'kWh',
      flow.powerProduced - flow.powerConsumed
    ));
    statuses.push(MockAnalytics.makeStatus(
      MetricKey.WATER,
      '水源',
      resources.water,
      resources.waterCapacity,
      'L',
      flow.waterProduced - flow.waterConsumed
    ));
    statuses.push(MockAnalytics.makeStatus(
      MetricKey.FOOD,
      '食物',
      resources.food,
      resources.foodCapacity,
      'kg',
      flow.foodProduced - flow.foodConsumed
    ));
    statuses.push(MockAnalytics.makeStatus(
      MetricKey.FUEL,
      '燃料',
      resources.fuel,
      resources.fuelCapacity,
      'L',
      -flow.fuelConsumed
    ));
    return statuses;
  }

  static computeSurvival(
    devices: Device[],
    resources: ResourceState,
    environment: EnvironmentState,
    events: DisasterEvent[],
    statuses: ResourceStatus[]
  ): SurvivalAssessment {
    const resourceScore: number = MockAnalytics.weightedResourceScore(statuses);
    const environmentScore: number = MockAnalytics.environmentScore(environment);
    const deviceScore: number = MockAnalytics.deviceHealthScore(devices);
    const protectionScore: number = MockAnalytics.protectionScore(devices);
    const baseScore: number = MockAnalytics.round(
      resourceScore * 0.35 +
      environmentScore * 0.25 +
      deviceScore * 0.25 +
      protectionScore * 0.15,
      1
    );
    let criticalEvents: number = 0;
    let warningEvents: number = 0;
    const riskReasons: string[] = [];
    for (const event of events) {
      if (event.status !== EventStatus.ACTIVE) {
        continue;
      }
      if (event.severity === EventSeverity.CRITICAL) {
        criticalEvents += 1;
        riskReasons.push(`严重事件：${event.title}`);
      } else if (event.severity === EventSeverity.WARNING) {
        warningEvents += 1;
        riskReasons.push(`警告事件：${event.title}`);
      }
    }
    const eventPenalty: number = MockAnalytics.round(
      Math.min(criticalEvents * 12, 36) + Math.min(warningEvents * 4, 16),
      1
    );
    let degradationCap: number = 100;
    const degradationReasons: string[] = [];
    const powerRatio: number = MockAnalytics.statusRatio(statuses, MetricKey.POWER);
    const waterRatio: number = MockAnalytics.statusRatio(statuses, MetricKey.WATER);
    const foodRatio: number = MockAnalytics.statusRatio(statuses, MetricKey.FOOD);
    const defense: Device | null = MockAnalytics.findDefense(devices);

    if (environment.oxygen < 18) {
      degradationCap = Math.min(degradationCap, 35);
      degradationReasons.push(`氧气 ${Formatter.oxygen(environment.oxygen)} 低于 18%，生存指数上限 35`);
      riskReasons.push('氧气低于紧急生存阈值');
    }
    if (powerRatio < 0.05) {
      degradationCap = Math.min(degradationCap, 25);
      degradationReasons.push('电力储备低于 5%，生存指数上限 25');
      riskReasons.push('电力储备低于 5%');
    }
    if (waterRatio < 0.05) {
      degradationCap = Math.min(degradationCap, 30);
      degradationReasons.push('水源储备低于 5%，生存指数上限 30');
      riskReasons.push('水源储备低于 5%');
    }
    if (foodRatio < 0.05) {
      degradationCap = Math.min(degradationCap, 30);
      degradationReasons.push('食物储备低于 5%，生存指数上限 30');
      riskReasons.push('食物储备低于 5%');
    }
    if (defense !== null && (defense.health < 30 || defense.status === DeviceStatus.FAULT)) {
      degradationCap = Math.min(degradationCap, 45);
      degradationReasons.push('防御系统失效或健康度低于 30%，生存指数上限 45');
      riskReasons.push('防御系统失效');
    }
    if (
      MockAnalytics.hasDeviceTypeFault(devices, DeviceType.GENERATOR) &&
      powerRatio < 0.2
    ) {
      degradationCap = Math.min(degradationCap, 40);
      degradationReasons.push('发电机故障且电力低于 20%，生存指数上限 40');
      riskReasons.push('发电机故障导致供电能力不足');
    }
    if (environment.temperature < 0 || environment.temperature > 40) {
      degradationCap = Math.min(degradationCap, 30);
      degradationReasons.push('温度超出 0–40°C 生存区间，生存指数上限 30');
      riskReasons.push('温度超出生存区间');
    }
    if (criticalEvents >= 2) {
      degradationCap = Math.min(degradationCap, 30);
      degradationReasons.push('两起以上严重事件同时存在，生存指数上限 30');
    }
    const index: number = MockAnalytics.round(
      MockAnalytics.clamp(Math.min(baseScore - eventPenalty, degradationCap), 0, 100),
      1
    );
    const level: SurvivalLevel = MockAnalytics.levelOf(index);
    const riskLevel: RiskLevel = MockAnalytics.riskOf(
      index,
      criticalEvents,
      warningEvents,
      powerRatio,
      environment.oxygen
    );
    for (const status of statuses) {
      if (status.ratio < 0.2) {
        riskReasons.push(`${status.label}仅剩 ${Formatter.number(status.ratio * 100, 0)}%`);
      } else if (status.sustainHours >= 0 && status.sustainHours <= 12) {
        riskReasons.push(`${status.label}${Formatter.sustain(status.sustainHours)}`);
      }
    }
    if (!MockAnalytics.isEnvironmentOk(environment)) {
      riskReasons.push('环境指标超出安全范围');
    }
    return {
      index: index,
      level: level,
      levelLabel: MockAnalytics.levelLabel(level),
      riskLevel: riskLevel,
      riskLabel: MockAnalytics.riskLabel(riskLevel),
      riskReasons: MockAnalytics.uniqueReasons(riskReasons),
      resourceScore: resourceScore,
      environmentScore: environmentScore,
      deviceScore: deviceScore,
      protectionScore: protectionScore,
      baseScore: baseScore,
      eventPenalty: eventPenalty,
      degradationCap: degradationCap,
      degradationReasons: degradationReasons
    };
  }

  static computeSummary(
    devices: Device[],
    resources: ResourceState,
    environment: EnvironmentState,
    events: DisasterEvent[],
    statuses: ResourceStatus[],
    survival: SurvivalAssessment | undefined = undefined
  ): DashboardSummary {
    const counts = MockAnalytics.countDevices(devices);
    let runningDrawWatts: number = 0;
    let generatorOutputWatts: number = 0;
    for (const device of devices) {
      if (device.status === DeviceStatus.RUNNING) {
        runningDrawWatts += device.powerDrawWatts;
        if (device.type === DeviceType.GENERATOR) {
          generatorOutputWatts += device.powerOutputWatts;
        }
      }
    }
    const assessment: SurvivalAssessment = survival !== undefined
      ? survival
      : MockAnalytics.computeSurvival(devices, resources, environment, events, statuses);
    const alerts: DashboardAlert[] = [];
    for (const status of statuses) {
      if (status.ratio <= 0.25) {
        alerts.push({
          title: `${status.label}储备偏低`,
          detail: `${Formatter.number(status.value, 1)} / ${Formatter.number(status.capacity, 1)} ${status.unit} · ${Formatter.sustain(status.sustainHours)}`,
          severity: status.ratio <= 0.10 ? EventSeverity.CRITICAL : EventSeverity.WARNING
        });
      } else if (status.sustainHours >= 0 && status.sustainHours <= 24) {
        alerts.push({
          title: `${status.label}即将耗尽`,
          detail: `${Formatter.number(status.value, 1)} ${status.unit} · ${Formatter.sustain(status.sustainHours)}`,
          severity: EventSeverity.WARNING
        });
      }
    }
    if (!MockAnalytics.isEnvironmentOk(environment)) {
      alerts.push({
        title: '环境指标异常',
        detail: '温度、湿度或空气质量超出舒适范围',
        severity: EventSeverity.WARNING
      });
    }
    if (counts.fault > 0) {
      alerts.push({
        title: `${counts.fault} 台设备故障`,
        detail: '请前往设备中心检查并检修',
        severity: EventSeverity.CRITICAL
      });
    }
    for (const event of events) {
      if (event.status === EventStatus.ACTIVE) {
        alerts.push({
          title: event.title,
          detail: event.description,
          severity: event.severity
        });
      }
    }
    let activeEvents: number = 0;
    for (const event of events) {
      if (event.status === EventStatus.ACTIVE) {
        activeEvents += 1;
      }
    }
    return {
      survivalIndex: assessment.index,
      level: assessment.level,
      levelLabel: assessment.levelLabel,
      riskLevel: assessment.riskLevel,
      riskLabel: assessment.riskLabel,
      riskReasons: assessment.riskReasons,
      runningDevices: counts.running,
      totalDevices: counts.total,
      faultDevices: counts.fault,
      activeEvents: activeEvents,
      netPowerKw: Math.round((generatorOutputWatts - runningDrawWatts) / 10) / 100,
      environmentOk: MockAnalytics.isEnvironmentOk(environment),
      alerts: alerts
    };
  }

  static computeStatistics(
    devices: Device[],
    environment: EnvironmentState,
    rules: AutomationRule[],
    events: DisasterEvent[],
    statuses: ResourceStatus[]
  ): StatisticsSummary {
    const counts = MockAnalytics.countDevices(devices);
    let healthSum: number = 0;
    for (const device of devices) {
      healthSum += device.health;
    }
    let activeRules: number = 0;
    for (const rule of rules) {
      if (rule.enabled) {
        activeRules += 1;
      }
    }
    let activeEvents: number = 0;
    let resolvedEvents: number = 0;
    for (const event of events) {
      if (event.status === EventStatus.ACTIVE) {
        activeEvents += 1;
      } else if (event.status === EventStatus.RESOLVED) {
        resolvedEvents += 1;
      }
    }
    return {
      totalDevices: counts.total,
      runningDevices: counts.running,
      idleDevices: counts.idle,
      faultDevices: counts.fault,
      averageHealth: counts.total > 0 ? MockAnalytics.round(healthSum / counts.total, 1) : 0,
      runningRatio: counts.total > 0 ? counts.running / counts.total : 0,
      idleRatio: counts.total > 0 ? counts.idle / counts.total : 0,
      faultRatio: counts.total > 0 ? counts.fault / counts.total : 0,
      totalRules: rules.length,
      activeRules: activeRules,
      activeEvents: activeEvents,
      resolvedEvents: resolvedEvents,
      averageResourceRatio: MockAnalytics.round(
        MockAnalytics.averageResourceScore(statuses),
        1
      ),
      environmentScore: MockAnalytics.environmentScore(environment)
    };
  }

  static buildTrend(summary: DashboardSummary, statuses: ResourceStatus[]): TrendPoint[] {
    const labels: string[] = ['D-6', 'D-5', 'D-4', 'D-3', 'D-2', 'D-1', '今日'];
    const offsets: number[] = [-9, -5, 3, 6, 2, -2, 0];
    let powerRatio: number = 0;
    let waterRatio: number = 0;
    for (const status of statuses) {
      if (status.metric === MetricKey.POWER) {
        powerRatio = status.ratio;
      } else if (status.metric === MetricKey.WATER) {
        waterRatio = status.ratio;
      }
    }
    const points: TrendPoint[] = [];
    for (let i = 0; i < labels.length; i++) {
      const delta: number = offsets[i];
      points.push({
        label: labels[i],
        survival: Math.round(MockAnalytics.clamp(summary.survivalIndex + delta, 0, 100)),
        power: Math.round(MockAnalytics.clamp(powerRatio * 100 + delta * 0.7, 0, 100)),
        water: Math.round(MockAnalytics.clamp(waterRatio * 100 + delta * 0.5, 0, 100))
      });
    }
    return points;
  }

  static isEnvironmentOk(environment: EnvironmentState): boolean {
    return environment.temperature >= 10 &&
      environment.temperature <= 30 &&
      environment.humidity >= 30 &&
      environment.humidity <= 70 &&
      environment.oxygen >= 19.5 &&
      environment.oxygen <= 22 &&
      environment.co2 <= 1200 &&
      environment.soilMoisture >= 30 &&
      environment.soilMoisture <= 80;
  }

  private static makeStatus(
    metric: MetricKey,
    label: string,
    value: number,
    capacity: number,
    unit: string,
    netRate: number
  ): ResourceStatus {
    const ratio: number = capacity > 0
      ? MockAnalytics.clamp(value / capacity, 0, 1)
      : 0;
    let sustainHours: number = -1;
    if (netRate < -0.0001) {
      sustainHours = value > 0 ? value / -netRate : 0;
    }
    return {
      metric: metric,
      label: label,
      value: value,
      capacity: capacity,
      ratio: ratio,
      unit: unit,
      netRate: netRate,
      sustainHours: sustainHours
    };
  }

  private static countDevices(devices: Device[]): DeviceCounts {
    const counts: DeviceCounts = {
      total: devices.length,
      running: 0,
      idle: 0,
      fault: 0
    };
    for (const device of devices) {
      if (device.status === DeviceStatus.RUNNING) {
        counts.running += 1;
      } else if (device.status === DeviceStatus.FAULT) {
        counts.fault += 1;
      } else {
        counts.idle += 1;
      }
    }
    return counts;
  }

  private static averageResourceScore(statuses: ResourceStatus[]): number {
    if (statuses.length === 0) {
      return 0;
    }
    let total: number = 0;
    for (const status of statuses) {
      total += status.ratio;
    }
    return total / statuses.length * 100;
  }

  private static weightedResourceScore(statuses: ResourceStatus[]): number {
    const power: number = MockAnalytics.statusRatio(statuses, MetricKey.POWER);
    const water: number = MockAnalytics.statusRatio(statuses, MetricKey.WATER);
    const food: number = MockAnalytics.statusRatio(statuses, MetricKey.FOOD);
    const fuel: number = MockAnalytics.statusRatio(statuses, MetricKey.FUEL);
    return MockAnalytics.round(
      (power * 0.35 + water * 0.30 + food * 0.20 + fuel * 0.15) * 100,
      1
    );
  }

  private static deviceHealthScore(devices: Device[]): number {
    if (devices.length === 0) {
      return 0;
    }
    let healthSum: number = 0;
    let runningCount: number = 0;
    let criticalTotal: number = 0;
    let criticalReady: number = 0;
    for (const device of devices) {
      healthSum += device.health;
      if (device.status === DeviceStatus.RUNNING) {
        runningCount += 1;
      }
      if (MockAnalytics.isCriticalDevice(device.type)) {
        criticalTotal += 1;
        if (device.status === DeviceStatus.RUNNING || device.enabled) {
          criticalReady += 1;
        }
      }
    }
    const averageHealth: number = healthSum / devices.length;
    const criticalRatio: number = criticalTotal > 0 ? criticalReady / criticalTotal * 100 : 0;
    const runningRatio: number = runningCount / devices.length * 100;
    return MockAnalytics.round(
      averageHealth * 0.50 + criticalRatio * 0.30 + runningRatio * 0.20,
      1
    );
  }

  private static protectionScore(devices: Device[]): number {
    const defense: Device | null = MockAnalytics.findDefense(devices);
    if (defense === null) {
      return 0;
    }
    let availability: number = 0;
    if (defense.status === DeviceStatus.RUNNING) {
      availability = 30;
    } else if (defense.enabled) {
      availability = 20;
    }
    return MockAnalytics.round(defense.health * 0.70 + availability, 1);
  }

  private static statusRatio(statuses: ResourceStatus[], metric: MetricKey): number {
    for (const status of statuses) {
      if (status.metric === metric) {
        return status.ratio;
      }
    }
    return 0;
  }

  private static findDefense(devices: Device[]): Device | null {
    for (const device of devices) {
      if (device.type === DeviceType.DEFENSE) {
        return device;
      }
    }
    return null;
  }

  private static hasDeviceTypeFault(devices: Device[], type: DeviceType): boolean {
    for (const device of devices) {
      if (device.type === type && device.status === DeviceStatus.FAULT) {
        return true;
      }
    }
    return false;
  }

  private static isCriticalDevice(type: DeviceType): boolean {
    return type === DeviceType.GENERATOR ||
      type === DeviceType.WATER_PURIFIER ||
      type === DeviceType.AIR_CIRCULATOR ||
      type === DeviceType.DEFENSE;
  }

  private static riskOf(
    index: number,
    criticalEvents: number,
    warningEvents: number,
    powerRatio: number,
    oxygen: number
  ): RiskLevel {
    if (index < 35 || powerRatio < 0.03 || oxygen < 17) {
      return RiskLevel.CRITICAL;
    }
    if (index < 65 || criticalEvents > 0) {
      return RiskLevel.HIGH;
    }
    if (index < 80 || warningEvents > 0) {
      return RiskLevel.MODERATE;
    }
    return RiskLevel.LOW;
  }

  private static riskLabel(level: RiskLevel): string {
    switch (level) {
      case RiskLevel.LOW:
        return '低风险';
      case RiskLevel.MODERATE:
        return '需要关注';
      case RiskLevel.HIGH:
        return '高风险';
      case RiskLevel.CRITICAL:
        return '极高风险';
      default:
        return '未知风险';
    }
  }

  private static uniqueReasons(reasons: string[]): string[] {
    const result: string[] = [];
    for (const reason of reasons) {
      if (reason.length > 0 && result.indexOf(reason) < 0) {
        result.push(reason);
      }
      if (result.length >= 6) {
        break;
      }
    }
    return result;
  }

  private static environmentScore(environment: EnvironmentState): number {
    const temperatureScore: number = MockAnalytics.clamp(
      100 - Math.abs(environment.temperature - 22) * 5,
      0,
      100
    );
    const humidityScore: number = MockAnalytics.clamp(
      100 - Math.abs(environment.humidity - 50) * 2,
      0,
      100
    );
    const oxygenScore: number = MockAnalytics.clamp(
      100 - Math.abs(environment.oxygen - 20.9) * 100,
      0,
      100
    );
    const co2Score: number = MockAnalytics.clamp(
      100 - Math.max(0, environment.co2 - 800) / 15,
      0,
      100
    );
    const soilScore: number = MockAnalytics.clamp(
      100 - Math.abs(environment.soilMoisture - 60) * 2,
      0,
      100
    );
    return MockAnalytics.round(
      temperatureScore * 0.30 +
      humidityScore * 0.15 +
      oxygenScore * 0.30 +
      co2Score * 0.15 +
      soilScore * 0.10,
      1
    );
  }

  private static levelOf(index: number): SurvivalLevel {
    if (index >= 80) {
      return SurvivalLevel.STABLE;
    }
    if (index >= 60) {
      return SurvivalLevel.ALERT;
    }
    if (index >= 35) {
      return SurvivalLevel.DANGER;
    }
    return SurvivalLevel.CRITICAL;
  }

  private static levelLabel(level: SurvivalLevel): string {
    switch (level) {
      case SurvivalLevel.STABLE:
        return '稳定运行';
      case SurvivalLevel.ALERT:
        return '需要关注';
      case SurvivalLevel.DANGER:
        return '危险';
      case SurvivalLevel.CRITICAL:
        return '危急';
      default:
        return '未知';
    }
  }

  private static clamp(value: number, min: number, max: number): number {
    if (value < min) {
      return min;
    }
    if (value > max) {
      return max;
    }
    return value;
  }

  private static round(value: number, digits: number): number {
    const factor: number = Math.pow(10, digits);
    return Math.round(value * factor) / factor;
  }
}
