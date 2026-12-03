import {
  ComparisonOperator,
  DeviceStatus,
  DeviceType,
  DiagnosisCategory,
  EventSeverity,
  EventStatus,
  EventType,
  LogCategory,
  LogSource,
  MetricKey,
  RiskLevel,
  RuleAction,
  RunMode
} from '../models/Enums';

export class Formatter {
  static number(value: number, digits: number = 0): string {
    if (!Number.isFinite(value)) {
      return '--';
    }
    const safeDigits: number = Math.max(0, Math.min(digits, 3));
    return value.toFixed(safeDigits);
  }

  static percent(value: number, capacity: number, digits: number = 0): string {
    if (!Number.isFinite(value) || !Number.isFinite(capacity) || capacity <= 0) {
      return '--';
    }
    return `${Formatter.number(value / capacity * 100, digits)}%`;
  }

  static resource(value: number, capacity: number, unit: string): string {
    return `${Formatter.number(value, 1)} / ${Formatter.number(capacity, 1)} ${unit}`;
  }

  static temperature(value: number): string {
    return `${Formatter.number(value, 1)}°C`;
  }

  static humidity(value: number): string {
    return `${Formatter.number(value, 1)}%`;
  }

  static oxygen(value: number): string {
    return `${Formatter.number(value, 1)}%`;
  }

  static co2(value: number): string {
    return `${Formatter.number(value, 0)} ppm`;
  }

  static soilMoisture(value: number): string {
    return `${Formatter.number(value, 1)}%`;
  }

  static metricValue(metric: MetricKey, value: number): string {
    switch (metric) {
      case MetricKey.TEMPERATURE:
        return Formatter.temperature(value);
      case MetricKey.HUMIDITY:
        return Formatter.humidity(value);
      case MetricKey.OXYGEN:
        return Formatter.oxygen(value);
      case MetricKey.CO2:
        return Formatter.co2(value);
      case MetricKey.SOIL_MOISTURE:
        return Formatter.soilMoisture(value);
      case MetricKey.POWER:
        return `${Formatter.number(value, 1)} kWh`;
      case MetricKey.WATER:
        return `${Formatter.number(value, 1)} L`;
      case MetricKey.FOOD:
        return `${Formatter.number(value, 1)} kg`;
      case MetricKey.FUEL:
        return `${Formatter.number(value, 1)} L`;
      default:
        return Formatter.number(value, 1);
    }
  }

  static metricLabel(metric: MetricKey): string {
    switch (metric) {
      case MetricKey.TEMPERATURE:
        return '温度';
      case MetricKey.HUMIDITY:
        return '湿度';
      case MetricKey.OXYGEN:
        return '氧气';
      case MetricKey.CO2:
        return '二氧化碳';
      case MetricKey.SOIL_MOISTURE:
        return '土壤湿度';
      case MetricKey.POWER:
        return '电力';
      case MetricKey.WATER:
        return '水源';
      case MetricKey.FOOD:
        return '食物';
      case MetricKey.FUEL:
        return '燃料';
      default:
        return '未知指标';
    }
  }

  static deviceTypeLabel(type: DeviceType): string {
    switch (type) {
      case DeviceType.GENERATOR:
        return '发电机';
      case DeviceType.WATER_PURIFIER:
        return '净水系统';
      case DeviceType.AIR_CIRCULATOR:
        return '空气循环';
      case DeviceType.REFRIGERATOR:
        return '冷藏舱';
      case DeviceType.HEATER:
        return '供暖装置';
      case DeviceType.LIGHTING:
        return '舱内照明';
      case DeviceType.HYDROPONICS:
        return '水培农场';
      case DeviceType.DEFENSE:
        return '防御系统';
      default:
        return '未知设备';
    }
  }

  static deviceStatusLabel(status: DeviceStatus): string {
    switch (status) {
      case DeviceStatus.RUNNING:
        return '运行中';
      case DeviceStatus.IDLE:
        return '待机';
      case DeviceStatus.FAULT:
        return '故障';
      case DeviceStatus.OFFLINE:
        return '离线';
      default:
        return '未知状态';
    }
  }

  static runModeLabel(mode: RunMode): string {
    switch (mode) {
      case RunMode.ECO:
        return '节能模式';
      case RunMode.NORMAL:
        return '正常模式';
      case RunMode.EMERGENCY:
        return '紧急模式';
      default:
        return '未知模式';
    }
  }

  static eventSeverityLabel(severity: EventSeverity): string {
    switch (severity) {
      case EventSeverity.INFO:
        return '提示';
      case EventSeverity.WARNING:
        return '警告';
      case EventSeverity.CRITICAL:
        return '严重';
      default:
        return '未知级别';
    }
  }

  static eventStatusLabel(status: EventStatus): string {
    switch (status) {
      case EventStatus.ACTIVE:
        return '处理中';
      case EventStatus.RESOLVED:
        return '已处理';
      default:
        return '未知状态';
    }
  }

  static eventTypeLabel(type: EventType): string {    switch (type) {
      case EventType.GENERATOR_FAILURE:
        return '发电机故障';
      case EventType.WATER_SYSTEM_FAILURE:
        return '净水系统故障';
      case EventType.AIR_CIRCULATION_FAILURE:
        return '空气循环故障';
      case EventType.PIPE_LEAK:
        return '管道渗漏';
      case EventType.TEMPERATURE_CONTROL_FAILURE:
        return '温控故障';
      case EventType.ENERGY_CRISIS:
        return '能源危机';
      case EventType.EXTERNAL_IMPACT:
        return '外部冲击';
      case EventType.ENVIRONMENT_ANOMALY:
        return '环境异常';
      case EventType.RESOURCE_SHORTAGE:
        return '资源短缺';
      case EventType.DEVICE_FAULT:
        return '设备故障';
      case EventType.DRILL:
        return '应急演练';
      default:
        return '未知事件';
    }
  }

  static riskLabel(level: RiskLevel): string {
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

  static diagnosisCategoryLabel(category: DiagnosisCategory): string {
    switch (category) {
      case DiagnosisCategory.DEVICE:
        return '设备';
      case DiagnosisCategory.RESOURCE:
        return '资源';
      case DiagnosisCategory.ENVIRONMENT:
        return '环境';
      case DiagnosisCategory.PROTECTION:
        return '防护';
      case DiagnosisCategory.AUTOMATION:
        return '自动化';
      default:
        return '未知';
    }
  }

  static logCategoryLabel(category: LogCategory): string {
    switch (category) {
      case LogCategory.SYSTEM:
        return '系统';
      case LogCategory.DATABASE:
        return '数据库';
      case LogCategory.DEVICE:
        return '设备';
      case LogCategory.AUTOMATION:
        return '自动化';
      case LogCategory.EVENT:
        return '事件';
      case LogCategory.RESOURCE:
        return '资源';
      case LogCategory.ENVIRONMENT:
        return '环境';
      case LogCategory.SETTINGS:
        return '设置';
      default:
        return '其他';
    }
  }

  static logSourceLabel(source: LogSource): string {
    switch (source) {
      case LogSource.SIMULATION:
        return '仿真';
      case LogSource.OPERATION:
        return '操作';
      default:
        return '未知';
    }
  }

  static comparisonLabel(operator: ComparisonOperator): string {
    switch (operator) {
      case ComparisonOperator.GT:
        return '大于';
      case ComparisonOperator.GTE:
        return '大于等于';
      case ComparisonOperator.LT:
        return '小于';
      case ComparisonOperator.LTE:
        return '小于等于';
      case ComparisonOperator.EQ:
        return '等于';
      default:
        return '未知条件';
    }
  }

  static ruleActionLabel(action: RuleAction): string {
    switch (action) {
      case RuleAction.TURN_ON:
        return '启动设备';
      case RuleAction.TURN_OFF:
        return '关闭设备';
      default:
        return '未知动作';
    }
  }

  static timeAgo(timestamp: number): string {
    if (!Number.isFinite(timestamp) || timestamp <= 0) {
      return '--';
    }
    const diff: number = Date.now() - timestamp;
    if (diff < 60 * 1000) {
      return '刚刚';
    }
    if (diff < 60 * 60 * 1000) {
      return `${Math.floor(diff / (60 * 1000))} 分钟前`;
    }
    if (diff < 24 * 60 * 60 * 1000) {
      return `${Math.floor(diff / (60 * 60 * 1000))} 小时前`;
    }
    return `${Math.floor(diff / (24 * 60 * 60 * 1000))} 天前`;
  }

  static dateTime(timestamp: number): string {
    if (!Number.isFinite(timestamp) || timestamp <= 0) {
      return '--';
    }
    const date = new Date(timestamp);
    return `${date.getFullYear()}-${Formatter.pad(date.getMonth() + 1)}-${Formatter.pad(date.getDate())} ${Formatter.pad(date.getHours())}:${Formatter.pad(date.getMinutes())}`;
  }

  static duration(totalMinutes: number): string {
    if (!Number.isFinite(totalMinutes) || totalMinutes < 0) {
      return '--';
    }
    const minutes: number = Math.floor(totalMinutes);
    if (minutes < 60) {
      return `${minutes} 分钟`;
    }
    const days: number = Math.floor(minutes / 1440);
    const hours: number = Math.floor((minutes % 1440) / 60);
    const remainingMinutes: number = minutes % 60;
    if (days > 0) {
      return hours > 0 ? `${days} 天 ${hours} 小时` : `${days} 天`;
    }
    return remainingMinutes > 0 ? `${hours} 小时 ${remainingMinutes} 分钟` : `${hours} 小时`;
  }

  static sustain(sustainHours: number): string {
    if (sustainHours < 0) {
      return '供需平衡';
    }
    if (!Number.isFinite(sustainHours)) {
      return '--';
    }
    return `预计 ${Formatter.duration(sustainHours * 60)} 后耗尽`;
  }

  static hours(value: number): string {
    if (!Number.isFinite(value)) {
      return '--';
    }
    return `${Formatter.number(value, 1)} 小时`;
  }

  private static pad(value: number): string {
    return value < 10 ? `0${value}` : `${value}`;
  }
}
