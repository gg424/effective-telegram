import { AutomationRule } from '../models/AutomationRule';
import { DiagnosisItem } from '../models/DiagnosisItem';
import { Device } from '../models/Device';
import { DisasterEvent } from '../models/DisasterEvent';
import {
  DeviceStatus,
  DeviceType,
  DiagnosisCategory,
  EventSeverity,
  EventStatus,
  EventType,
  MetricKey
} from '../models/Enums';
import { EnvironmentState } from '../models/EnvironmentState';
import { ResourceStatus } from '../models/DashboardSummary';
import { Formatter } from '../utils/Formatter';

export class DiagnosticsEngine {
  static diagnose(
    devices: Device[],
    environment: EnvironmentState,
    rules: AutomationRule[],
    events: DisasterEvent[],
    statuses: ResourceStatus[]
  ): DiagnosisItem[] {
    const items: DiagnosisItem[] = [];

    for (const device of devices) {
      if (device.status === DeviceStatus.FAULT) {
        items.push({
          id: `device-fault-${device.id}`,
          category: DeviceStatus.FAULT === device.status
            ? DiagnosticsEngine.categoryOf(device.type)
            : DiagnosisCategory.DEVICE,
          severity: DiagnosticsEngine.isCriticalDevice(device.type)
            ? EventSeverity.CRITICAL : EventSeverity.WARNING,
          title: `${device.name}故障`,
          evidence: `${Formatter.deviceTypeLabel(device.type)} · 健康度 ${Formatter.number(device.health, 1)}% · ${device.faultCode.length > 0 ? device.faultCode : '未返回故障码'}`,
          recommendation: DiagnosticsEngine.deviceRecommendation(device),
          affectedDeviceId: device.id
        });
      } else if (device.status === DeviceStatus.RUNNING && device.health < 20) {
        items.push({
          id: `device-wear-${device.id}`,
          category: DiagnosisCategory.DEVICE,
          severity: EventSeverity.WARNING,
          title: `${device.name}健康度临界`,
          evidence: `健康度 ${Formatter.number(device.health, 1)}%，继续运行可能在下一周期进入故障`,
          recommendation: '尽快执行预防性维护，或切换到备用设备。',
          affectedDeviceId: device.id
        });
      }
    }

    let offlineCount: number = 0;
    let offlineNames: string = '';
    for (const device of devices) {
      if (device.status === DeviceStatus.OFFLINE) {
        offlineCount += 1;
        offlineNames = offlineNames.length === 0 ? device.name : `${offlineNames}、${device.name}`;
      }
    }
    if (offlineCount > 0) {
      const power: ResourceStatus | null = DiagnosticsEngine.statusOf(statuses, MetricKey.POWER);
      items.push({
        id: 'device-offline-power',
        category: DiagnosisCategory.RESOURCE,
        severity: EventSeverity.WARNING,
        title: `${offlineCount} 台设备因供电不足离线`,
        evidence: power === null
          ? `${offlineNames} 处于离线状态`
          : `${offlineNames} 离线；电力 ${Formatter.number(power.value, 1)} kWh（${Formatter.number(power.ratio * 100, 0)}%）`,
        recommendation: '恢复发电或补充电力，并关闭非关键负载，等待电压恢复到启动阈值。',
        affectedDeviceId: ''
      });
    }

    for (const status of statuses) {
      if (status.ratio < 0.2) {
        items.push({
          id: `resource-low-${status.metric}`,
          category: DiagnosisCategory.RESOURCE,
          severity: status.ratio < 0.1 ? EventSeverity.CRITICAL : EventSeverity.WARNING,
          title: `${status.label}储备不足`,
          evidence: `剩余 ${Formatter.number(status.value, 1)} / ${Formatter.number(status.capacity, 1)} ${status.unit}（${Formatter.number(status.ratio * 100, 0)}%），净流量 ${status.netRate > 0 ? '+' : ''}${Formatter.number(status.netRate, 2)}/h，${Formatter.sustain(status.sustainHours)}`,
          recommendation: DiagnosticsEngine.resourceRecommendation(status.metric),
          affectedDeviceId: `resource:${status.metric}`
        });
      } else if (status.sustainHours >= 0 && status.sustainHours <= 12) {
        items.push({
          id: `resource-sustain-${status.metric}`,
          category: DiagnosisCategory.RESOURCE,
          severity: EventSeverity.WARNING,
          title: `${status.label}即将耗尽`,
          evidence: `按当前净流量 ${Formatter.number(status.netRate, 2)}/h，${Formatter.sustain(status.sustainHours)}`,
          recommendation: DiagnosticsEngine.resourceRecommendation(status.metric),
          affectedDeviceId: `resource:${status.metric}`
        });
      }
    }

    if (environment.oxygen < 19.5) {
      items.push({
        id: 'environment-oxygen',
        category: DiagnosisCategory.ENVIRONMENT,
        severity: environment.oxygen < 18 ? EventSeverity.CRITICAL : EventSeverity.WARNING,
        title: '氧气浓度低于安全范围',
        evidence: `当前 ${Formatter.oxygen(environment.oxygen)}，安全下限 19.5%`,
        recommendation: '恢复空气循环与水培供氧；若设备故障，先执行应急处置。',
        affectedDeviceId: ''
      });
    }
    if (environment.co2 > 1200) {
      items.push({
        id: 'environment-co2',
        category: DiagnosisCategory.ENVIRONMENT,
        severity: environment.co2 > 2000 ? EventSeverity.CRITICAL : EventSeverity.WARNING,
        title: '二氧化碳浓度过高',
        evidence: `当前 ${Formatter.co2(environment.co2)}，安全上限 1200 ppm`,
        recommendation: '加强通风，检查空气循环设备与燃烧/发电排放。',
        affectedDeviceId: ''
      });
    }
    if (environment.temperature < 10 || environment.temperature > 30) {
      items.push({
        id: 'environment-temperature',
        category: DiagnosisCategory.ENVIRONMENT,
        severity: environment.temperature < 0 || environment.temperature > 40
          ? EventSeverity.CRITICAL : EventSeverity.WARNING,
        title: '舱内温度偏离安全范围',
        evidence: `当前 ${Formatter.temperature(environment.temperature)}，安全区间 10–30°C`,
        recommendation: '检查供暖/冷藏设备与温控执行器，恢复环境调节能力。',
        affectedDeviceId: ''
      });
    }
    if (environment.humidity < 30 || environment.humidity > 70) {
      items.push({
        id: 'environment-humidity',
        category: DiagnosisCategory.ENVIRONMENT,
        severity: EventSeverity.WARNING,
        title: '舱内湿度偏离安全范围',
        evidence: `当前 ${Formatter.humidity(environment.humidity)}，安全区间 30–70%`,
        recommendation: '检查水路泄漏、净水系统与空气循环。',
        affectedDeviceId: ''
      });
    }
    if (environment.soilMoisture < 30 || environment.soilMoisture > 80) {
      items.push({
        id: 'environment-soil',
        category: DiagnosisCategory.ENVIRONMENT,
        severity: EventSeverity.WARNING,
        title: '土壤湿度偏离安全范围',
        evidence: `当前 ${Formatter.soilMoisture(environment.soilMoisture)}，安全区间 30–80%`,
        recommendation: '检查灌溉、水培与水路泄漏。',
        affectedDeviceId: ''
      });
    }

    for (const event of events) {
      if (event.status !== EventStatus.ACTIVE) {
        continue;
      }
      if (event.type === EventType.PIPE_LEAK) {
        const water: ResourceStatus | null = DiagnosticsEngine.statusOf(statuses, MetricKey.WATER);
        items.push({
          id: `event-${event.id}`,
          category: DiagnosisCategory.RESOURCE,
          severity: EventSeverity.WARNING,
          title: '管道泄漏仍在持续',
          evidence: water === null
            ? event.description
            : `${event.description} 当前水源 ${Formatter.number(water.value, 1)} L，净流量 ${Formatter.number(water.netRate, 2)}/h`,
          recommendation: '在事件中心执行“封堵漏点”，否则水源会按周期持续减少。',
          affectedDeviceId: event.affectedDeviceId
        });
      } else if (event.type === EventType.ENERGY_CRISIS) {
        const power: ResourceStatus | null = DiagnosticsEngine.statusOf(statuses, MetricKey.POWER);
        items.push({
          id: `event-${event.id}`,
          category: DiagnosisCategory.RESOURCE,
          severity: EventSeverity.CRITICAL,
          title: '能源危机未解除',
          evidence: power === null
            ? event.description
            : `电力 ${Formatter.number(power.value, 1)} / ${Formatter.number(power.capacity, 1)} kWh（${Formatter.number(power.ratio * 100, 0)}%），${Formatter.sustain(power.sustainHours)}`,
          recommendation: '执行应急处置切断非关键负载，并补充电力或恢复发电机。',
          affectedDeviceId: event.affectedDeviceId
        });
      } else if (event.type === EventType.EXTERNAL_IMPACT) {
        const defense: Device | null = DiagnosticsEngine.findDefense(devices);
        items.push({
          id: `event-${event.id}`,
          category: DiagnosisCategory.PROTECTION,
          severity: defense !== null && defense.status === DeviceStatus.FAULT
            ? EventSeverity.CRITICAL : EventSeverity.WARNING,
          title: '外部冲击威胁未解除',
          evidence: defense === null
            ? event.description
            : `防御系统 ${defense.status === DeviceStatus.FAULT ? '故障' : Formatter.deviceStatusLabel(defense.status)}，健康度 ${Formatter.number(defense.health, 1)}%`,
          recommendation: '执行应急处置修复防御外壳；防御恢复前生存指数受保护能力上限约束。',
          affectedDeviceId: event.affectedDeviceId
        });
      }
    }

    for (const rule of rules) {
      if (!rule.enabled) {
        continue;
      }
      const target: Device | null = DiagnosticsEngine.findDevice(devices, rule.targetDeviceId);
      if (target !== null && target.status === DeviceStatus.FAULT) {
        items.push({
          id: `rule-target-fault-${rule.id}`,
          category: DiagnosisCategory.AUTOMATION,
          severity: EventSeverity.WARNING,
          title: `规则「${rule.name}」目标设备故障`,
          evidence: `目标 ${target.name} 处于故障状态，规则将跳过执行`,
          recommendation: '修复目标设备，或停用该规则并改用备用设备。',
          affectedDeviceId: target.id
        });
      }
    }

    items.sort((left: DiagnosisItem, right: DiagnosisItem) => {
      const severityDiff: number =
        DiagnosticsEngine.severityRank(right.severity) - DiagnosticsEngine.severityRank(left.severity);
      if (severityDiff !== 0) {
        return severityDiff;
      }
      return left.title.localeCompare(right.title);
    });
    return items;
  }

  private static statusOf(statuses: ResourceStatus[], metric: MetricKey): ResourceStatus | null {
    for (const status of statuses) {
      if (status.metric === metric) {
        return status;
      }
    }
    return null;
  }

  private static findDevice(devices: Device[], deviceId: string): Device | null {
    for (const device of devices) {
      if (device.id === deviceId) {
        return device;
      }
    }
    return null;
  }

  private static findDefense(devices: Device[]): Device | null {
    for (const device of devices) {
      if (device.type === DeviceType.DEFENSE) {
        return device;
      }
    }
    return null;
  }

  private static categoryOf(type: DeviceType): DiagnosisCategory {
    if (type === DeviceType.DEFENSE) {
      return DiagnosisCategory.PROTECTION;
    }
    return DiagnosisCategory.DEVICE;
  }

  private static isCriticalDevice(type: DeviceType): boolean {
    return type === DeviceType.GENERATOR ||
      type === DeviceType.WATER_PURIFIER ||
      type === DeviceType.AIR_CIRCULATOR ||
      type === DeviceType.DEFENSE;
  }

  private static deviceRecommendation(device: Device): string {
    switch (device.type) {
      case DeviceType.GENERATOR:
        return '立即检修发电机；若燃料不足，先补充燃料再尝试重启。';
      case DeviceType.WATER_PURIFIER:
        return '更换净水膜并检查进水压力，恢复后水源生产会重新开始。';
      case DeviceType.AIR_CIRCULATOR:
        return '清理风机与滤网；恢复前关注氧气和二氧化碳趋势。';
      case DeviceType.REFRIGERATOR:
      case DeviceType.HEATER:
        return '检修温控执行器，避免舱温继续向极端漂移。';
      case DeviceType.DEFENSE:
        return '修复防御外壳并恢复警戒，防御失效会限制生存指数上限。';
      default:
        return '执行检修，恢复设备后再纳入自动化联动。';
    }
  }

  private static resourceRecommendation(metric: MetricKey): string {
    switch (metric) {
      case MetricKey.POWER:
        return '启动或修复发电机、补充电力，并降低非关键负载。';
      case MetricKey.WATER:
        return '修复净水系统或补充水源；检查是否存在管道泄漏。';
      case MetricKey.FOOD:
        return '恢复水培农场或补充食物储备。';
      case MetricKey.FUEL:
        return '补充燃料，避免发电机因燃料不足停机。';
      default:
        return '补充该资源并检查生产设备。';
    }
  }

  private static severityRank(severity: EventSeverity): number {
    if (severity === EventSeverity.CRITICAL) {
      return 3;
    }
    if (severity === EventSeverity.WARNING) {
      return 2;
    }
    return 1;
  }
}
