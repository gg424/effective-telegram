import { SimulationConstants } from '../common/constants/SimulationConstants';
import { Device } from '../models/Device';
import { DisasterEvent } from '../models/DisasterEvent';
import {
  DeviceStatus,
  DeviceType,
  EventSeverity,
  EventStatus,
  EventType
} from '../models/Enums';
import { EnvironmentState } from '../models/EnvironmentState';
import { HazardDefinition } from '../models/HazardDefinition';
import { ResourceState } from '../models/ResourceState';

export interface HazardTriggerResult {
  success: boolean;
  message: string;
  devices: Device[];
  environment: EnvironmentState;
  resources: ResourceState;
  event: DisasterEvent | null;
}

export interface HazardRecoveryResult {
  success: boolean;
  message: string;
  devices: Device[];
  environment: EnvironmentState;
  resources: ResourceState;
  resolution: string;
}

export interface ActiveHazardResult {
  devices: Device[];
  environment: EnvironmentState;
  resources: ResourceState;
}

export class HazardEngine {
  static readonly HAZARD_TYPES: EventType[] = [
    EventType.GENERATOR_FAILURE,
    EventType.WATER_SYSTEM_FAILURE,
    EventType.AIR_CIRCULATION_FAILURE,
    EventType.PIPE_LEAK,
    EventType.TEMPERATURE_CONTROL_FAILURE,
    EventType.ENERGY_CRISIS,
    EventType.EXTERNAL_IMPACT
  ];

  static isHazard(type: EventType): boolean {
    return HazardEngine.HAZARD_TYPES.indexOf(type) >= 0;
  }

  static definition(type: EventType): HazardDefinition {
    switch (type) {
      case EventType.GENERATOR_FAILURE:
        return {
          type: type,
          title: '主发电机故障',
          severity: EventSeverity.CRITICAL,
          targetLabel: '发电机',
          recoveryLabel: '更换轴承并重启发电机',
          description: '发电机轴承失效，输出中断，基地余热下降。'
        };
      case EventType.WATER_SYSTEM_FAILURE:
        return {
          type: type,
          title: '净水系统故障',
          severity: EventSeverity.WARNING,
          targetLabel: '净水系统',
          recoveryLabel: '更换净水膜并恢复供水',
          description: '净水膜破裂，产水中断，湿度与土壤含水下降。'
        };
      case EventType.AIR_CIRCULATION_FAILURE:
        return {
          type: type,
          title: '空气循环故障',
          severity: EventSeverity.CRITICAL,
          targetLabel: '空气循环',
          recoveryLabel: '清理风机并恢复通风',
          description: '风机卡死，氧气下降、二氧化碳累积。'
        };
      case EventType.PIPE_LEAK:
        return {
          type: type,
          title: '水管泄漏',
          severity: EventSeverity.WARNING,
          targetLabel: '水路',
          recoveryLabel: '封堵漏点并减压',
          description: '主管路破裂，水源持续流失，舱内湿度上升。'
        };
      case EventType.TEMPERATURE_CONTROL_FAILURE:
        return {
          type: type,
          title: '温控失效',
          severity: EventSeverity.WARNING,
          targetLabel: '温控设备',
          recoveryLabel: '更换执行器并恢复温控',
          description: '温控执行器失效，舱内温度向极端漂移。'
        };
      case EventType.ENERGY_CRISIS:
        return {
          type: type,
          title: '能源危机',
          severity: EventSeverity.CRITICAL,
          targetLabel: '电力系统',
          recoveryLabel: '切断非关键负载并稳定电网',
          description: '电网电压崩溃，电力储备骤降，非关键负载被切断。'
        };
      case EventType.EXTERNAL_IMPACT:
        return {
          type: type,
          title: '外部冲击',
          severity: EventSeverity.CRITICAL,
          targetLabel: '防御系统',
          recoveryLabel: '修复防御外壳并恢复警戒',
          description: '外部冲击命中基地，防御系统受损，物资与舱体环境受影响。'
        };
      default:
        return {
          type: type,
          title: '未知灾害',
          severity: EventSeverity.WARNING,
          targetLabel: '基地',
          recoveryLabel: '执行应急处置',
          description: '未知灾害。'
        };
    }
  }

  static trigger(
    type: EventType,
    inputDevices: Device[],
    inputEnvironment: EnvironmentState,
    inputResources: ResourceState,
    now: number
  ): HazardTriggerResult {
    if (!HazardEngine.isHazard(type)) {
      return {
        success: false,
        message: '不支持的灾害类型',
        devices: inputDevices,
        environment: inputEnvironment,
        resources: inputResources,
        event: null
      };
    }
    const devices: Device[] = HazardEngine.cloneDevices(inputDevices);
    const environment: EnvironmentState = HazardEngine.cloneEnvironment(inputEnvironment);
    const resources: ResourceState = HazardEngine.cloneResources(inputResources);
    const definition: HazardDefinition = HazardEngine.definition(type);
    let affectedDeviceId: string = '';
    let detail: string = definition.description;

    switch (type) {
      case EventType.GENERATOR_FAILURE: {
        const index: number = HazardEngine.findByType(devices, DeviceType.GENERATOR);
        if (index < 0) {
          return HazardEngine.failure(inputDevices, inputEnvironment, inputResources, '基地没有可故障的发电机');
        }
        affectedDeviceId = devices[index].id;
        HazardEngine.damageDevice(devices[index], 'E-21 发电机机械故障', now);
        environment.temperature = HazardEngine.clamp(environment.temperature - 1.8, 0, 50);
        environment.co2 = HazardEngine.clamp(environment.co2 + 40, 0, 5000);
        detail = `发电机停机，舱温下降 1.8°C，二氧化碳上升。`;
        break;
      }
      case EventType.WATER_SYSTEM_FAILURE: {
        const index: number = HazardEngine.findByType(devices, DeviceType.WATER_PURIFIER);
        if (index < 0) {
          return HazardEngine.failure(inputDevices, inputEnvironment, inputResources, '基地没有可故障的净水系统');
        }
        affectedDeviceId = devices[index].id;
        HazardEngine.damageDevice(devices[index], 'E-31 净水膜破裂', now);
        resources.water = HazardEngine.clamp(
          resources.water - Math.max(5, resources.waterCapacity * 0.03),
          0,
          resources.waterCapacity
        );
        environment.humidity = HazardEngine.clamp(environment.humidity - 4, 0, 100);
        environment.soilMoisture = HazardEngine.clamp(environment.soilMoisture - 3, 0, 100);
        detail = `产水中断，水源减少，湿度下降 4%。`;
        break;
      }
      case EventType.AIR_CIRCULATION_FAILURE: {
        const index: number = HazardEngine.findByType(devices, DeviceType.AIR_CIRCULATOR);
        if (index < 0) {
          return HazardEngine.failure(inputDevices, inputEnvironment, inputResources, '基地没有可故障的空气循环设备');
        }
        affectedDeviceId = devices[index].id;
        HazardEngine.damageDevice(devices[index], 'E-41 风机卡死', now);
        environment.oxygen = HazardEngine.clamp(environment.oxygen - 1.2, 0, 25);
        environment.co2 = HazardEngine.clamp(environment.co2 + 120, 0, 5000);
        environment.humidity = HazardEngine.clamp(environment.humidity + 2, 0, 100);
        detail = `通风中断，氧气下降 1.2%，二氧化碳上升 120 ppm。`;
        break;
      }
      case EventType.PIPE_LEAK: {
        const index: number = HazardEngine.findByType(devices, DeviceType.WATER_PURIFIER);
        affectedDeviceId = index >= 0 ? devices[index].id : '';
        resources.water = HazardEngine.clamp(
          resources.water - Math.max(12, resources.waterCapacity * 0.04),
          0,
          resources.waterCapacity
        );
        environment.humidity = HazardEngine.clamp(environment.humidity + 10, 0, 100);
        environment.soilMoisture = HazardEngine.clamp(environment.soilMoisture + 6, 0, 100);
        environment.temperature = HazardEngine.clamp(environment.temperature - 0.5, 0, 50);
        detail = `主管路破裂，水源快速流失，湿度上升 10%，泄漏将持续到处置完成。`;
        break;
      }
      case EventType.TEMPERATURE_CONTROL_FAILURE: {
        const index: number = HazardEngine.findTemperatureDevice(devices);
        if (index < 0) {
          return HazardEngine.failure(inputDevices, inputEnvironment, inputResources, '基地没有可故障的温控设备');
        }
        affectedDeviceId = devices[index].id;
        HazardEngine.damageDevice(devices[index], 'E-51 温控执行器失效', now);
        const direction: number = environment.temperature >= 22 ? 1 : -1;
        environment.temperature = HazardEngine.clamp(
          environment.temperature + direction * 7,
          0,
          50
        );
        environment.humidity = HazardEngine.clamp(environment.humidity + 2, 0, 100);
        detail = `温控执行器失效，舱温向${direction > 0 ? '高温' : '低温'}方向漂移 7°C。`;
        break;
      }
      case EventType.ENERGY_CRISIS: {
        affectedDeviceId = 'resource:power';
        resources.power = HazardEngine.clamp(resources.power * 0.35, 0, resources.powerCapacity);
        HazardEngine.setDeviceDisabled(devices, DeviceType.LIGHTING, now);
        HazardEngine.setDeviceDisabled(devices, DeviceType.HYDROPONICS, now);
        environment.temperature = HazardEngine.clamp(environment.temperature + 3, 0, 50);
        environment.co2 = HazardEngine.clamp(environment.co2 + 60, 0, 5000);
        environment.oxygen = HazardEngine.clamp(environment.oxygen - 0.5, 0, 25);
        detail = `电力储备骤降至 35%，照明与水培被切断，环境开始恶化。`;
        break;
      }
      case EventType.EXTERNAL_IMPACT: {
        const index: number = HazardEngine.findByType(devices, DeviceType.DEFENSE);
        if (index < 0) {
          return HazardEngine.failure(inputDevices, inputEnvironment, inputResources, '基地没有可受损的防御系统');
        }
        affectedDeviceId = devices[index].id;
        HazardEngine.damageDevice(devices[index], 'E-61 防御外壳受损', now);
        resources.food = HazardEngine.clamp(
          resources.food - Math.max(5, resources.foodCapacity * 0.03),
          0,
          resources.foodCapacity
        );
        resources.water = HazardEngine.clamp(
          resources.water - Math.max(5, resources.waterCapacity * 0.02),
          0,
          resources.waterCapacity
        );
        environment.temperature = HazardEngine.clamp(environment.temperature - 2.5, 0, 50);
        environment.humidity = HazardEngine.clamp(environment.humidity + 4, 0, 100);
        environment.co2 = HazardEngine.clamp(environment.co2 + 30, 0, 5000);
        detail = `防御系统受损，部分物资损失，舱温下降 2.5°C、湿度上升 4%。`;
        break;
      }
      default:
        return HazardEngine.failure(inputDevices, inputEnvironment, inputResources, '不支持的灾害类型');
    }

    environment.updatedAt = now;
    resources.updatedAt = now;
    const event: DisasterEvent = {
      id: `evt-hazard-${type}-${now}`,
      type: type,
      title: definition.title,
      description: detail,
      severity: definition.severity,
      status: EventStatus.ACTIVE,
      startedAt: now,
      resolvedAt: 0,
      affectedDeviceId: affectedDeviceId,
      resolution: ''
    };
    return {
      success: true,
      message: `${definition.title}已触发`,
      devices: devices,
      environment: environment,
      resources: resources,
      event: event
    };
  }

  static recover(
    event: DisasterEvent,
    inputDevices: Device[],
    inputEnvironment: EnvironmentState,
    inputResources: ResourceState,
    now: number
  ): HazardRecoveryResult {
    const devices: Device[] = HazardEngine.cloneDevices(inputDevices);
    const environment: EnvironmentState = HazardEngine.cloneEnvironment(inputEnvironment);
    const resources: ResourceState = HazardEngine.cloneResources(inputResources);
    let resolution: string = '';

    switch (event.type) {
      case EventType.GENERATOR_FAILURE:
      case EventType.WATER_SYSTEM_FAILURE:
      case EventType.AIR_CIRCULATION_FAILURE:
      case EventType.TEMPERATURE_CONTROL_FAILURE:
      case EventType.EXTERNAL_IMPACT: {
        const index: number = HazardEngine.findDeviceIndex(devices, event.affectedDeviceId);
        if (index < 0) {
          return HazardEngine.recoveryFailure(inputDevices, inputEnvironment, inputResources, '受影响设备不存在');
        }
        HazardEngine.repairDevice(devices[index], resources, now);
        if (event.type === EventType.GENERATOR_FAILURE) {
          environment.temperature = HazardEngine.clamp(environment.temperature + 1, 0, 50);
          resolution = '轴承已更换，发电机恢复运行，舱温开始回升';
        } else if (event.type === EventType.WATER_SYSTEM_FAILURE) {
          environment.humidity = HazardEngine.clamp(environment.humidity + 3, 0, 100);
          environment.soilMoisture = HazardEngine.clamp(environment.soilMoisture + 2, 0, 100);
          resolution = '净水膜已更换，供水恢复，湿度开始回升';
        } else if (event.type === EventType.AIR_CIRCULATION_FAILURE) {
          environment.oxygen = HazardEngine.clamp(environment.oxygen + 0.3, 0, 25);
          environment.co2 = HazardEngine.clamp(environment.co2 - 30, 0, 5000);
          resolution = '风机已清理，通风恢复，空气质量开始改善';
        } else if (event.type === EventType.TEMPERATURE_CONTROL_FAILURE) {
          const direction: number = environment.temperature > 22 ? -1 : 1;
          environment.temperature = HazardEngine.clamp(
            environment.temperature + direction * 2,
            0,
            50
          );
          resolution = '温控执行器已更换，温度向目标区间回落';
        } else {
          environment.temperature = HazardEngine.clamp(environment.temperature + 1, 0, 50);
          resolution = '防御外壳已修复，警戒恢复，舱体环境开始稳定';
        }
        break;
      }
      case EventType.PIPE_LEAK: {
        environment.humidity = HazardEngine.clamp(environment.humidity - 8, 0, 100);
        environment.soilMoisture = HazardEngine.clamp(environment.soilMoisture - 4, 0, 100);
        resolution = '漏点已封堵，持续失水停止，舱内湿度开始回落';
        break;
      }
      case EventType.ENERGY_CRISIS: {
        HazardEngine.setDeviceEnabled(devices, DeviceType.LIGHTING, resources, now);
        HazardEngine.setDeviceEnabled(devices, DeviceType.HYDROPONICS, resources, now);
        environment.temperature = HazardEngine.clamp(environment.temperature - 1, 0, 50);
        environment.co2 = HazardEngine.clamp(environment.co2 - 20, 0, 5000);
        resolution = '非关键负载已按供电能力恢复，电网电压稳定';
        break;
      }
      default:
        return HazardEngine.recoveryFailure(inputDevices, inputEnvironment, inputResources, '该事件不支持灾害处置');
    }

    environment.updatedAt = now;
    resources.updatedAt = now;
    return {
      success: true,
      message: '应急处置完成',
      devices: devices,
      environment: environment,
      resources: resources,
      resolution: resolution
    };
  }

  static applyActiveEffects(
    events: DisasterEvent[],
    inputDevices: Device[],
    inputEnvironment: EnvironmentState,
    inputResources: ResourceState,
    hours: number,
    now: number
  ): ActiveHazardResult {
    const devices: Device[] = HazardEngine.cloneDevices(inputDevices);
    const environment: EnvironmentState = HazardEngine.cloneEnvironment(inputEnvironment);
    const resources: ResourceState = HazardEngine.cloneResources(inputResources);
    for (const event of events) {
      if (event.status !== EventStatus.ACTIVE || !HazardEngine.isHazard(event.type)) {
        continue;
      }
      switch (event.type) {
        case EventType.PIPE_LEAK:
          resources.water = HazardEngine.clamp(
            resources.water - SimulationConstants.PIPE_LEAK_WATER_PER_HOUR * hours,
            0,
            resources.waterCapacity
          );
          environment.humidity = HazardEngine.clamp(
            environment.humidity + SimulationConstants.PIPE_LEAK_HUMIDITY_PER_HOUR * hours,
            0,
            100
          );
          environment.soilMoisture = HazardEngine.clamp(
            environment.soilMoisture + SimulationConstants.PIPE_LEAK_SOIL_PER_HOUR * hours,
            0,
            100
          );
          break;
        case EventType.ENERGY_CRISIS:
          resources.power = HazardEngine.clamp(
            resources.power - SimulationConstants.ENERGY_CRISIS_POWER_PER_HOUR * hours,
            0,
            resources.powerCapacity
          );
          environment.temperature = HazardEngine.clamp(
            environment.temperature + SimulationConstants.ENERGY_CRISIS_TEMP_PER_HOUR * hours,
            0,
            50
          );
          environment.co2 = HazardEngine.clamp(
            environment.co2 + SimulationConstants.ENERGY_CRISIS_CO2_PER_HOUR * hours,
            0,
            5000
          );
          break;
        case EventType.EXTERNAL_IMPACT: {
          const index: number = HazardEngine.findDeviceIndex(devices, event.affectedDeviceId);
          if (index >= 0 && devices[index].status === DeviceStatus.FAULT) {
            devices[index].health = HazardEngine.clamp(
              devices[index].health - SimulationConstants.EXTERNAL_DEFENSE_WEAR_PER_HOUR * hours,
              0,
              100
            );
          }
          environment.temperature = HazardEngine.clamp(
            environment.temperature - SimulationConstants.EXTERNAL_TEMP_PER_HOUR * hours,
            0,
            50
          );
          environment.co2 = HazardEngine.clamp(
            environment.co2 + SimulationConstants.EXTERNAL_CO2_PER_HOUR * hours,
            0,
            5000
          );
          break;
        }
        case EventType.GENERATOR_FAILURE:
          environment.temperature = HazardEngine.clamp(
            environment.temperature - SimulationConstants.GENERATOR_LOSS_TEMP_PER_HOUR * hours,
            0,
            50
          );
          break;
        case EventType.WATER_SYSTEM_FAILURE:
          environment.humidity = HazardEngine.clamp(
            environment.humidity - SimulationConstants.WATER_FAILURE_HUMIDITY_PER_HOUR * hours,
            0,
            100
          );
          environment.soilMoisture = HazardEngine.clamp(
            environment.soilMoisture - SimulationConstants.WATER_FAILURE_SOIL_PER_HOUR * hours,
            0,
            100
          );
          break;
        case EventType.AIR_CIRCULATION_FAILURE:
          environment.oxygen = HazardEngine.clamp(
            environment.oxygen - SimulationConstants.AIR_FAILURE_OXYGEN_PER_HOUR * hours,
            0,
            25
          );
          environment.co2 = HazardEngine.clamp(
            environment.co2 + SimulationConstants.AIR_FAILURE_CO2_PER_HOUR * hours,
            0,
            5000
          );
          break;
        case EventType.TEMPERATURE_CONTROL_FAILURE: {
          const direction: number = environment.temperature >= 22 ? 1 : -1;
          environment.temperature = HazardEngine.clamp(
            environment.temperature + direction * SimulationConstants.TEMP_CONTROL_DRIFT_PER_HOUR * hours,
            0,
            50
          );
          break;
        }
        default:
          break;
      }
    }
    environment.updatedAt = now;
    resources.updatedAt = now;
    return {
      devices: devices,
      environment: environment,
      resources: resources
    };
  }

  static hasActiveHazardForDevice(events: DisasterEvent[], deviceId: string): boolean {
    for (const event of events) {
      if (
        event.status === EventStatus.ACTIVE &&
        HazardEngine.isHazard(event.type) &&
        event.affectedDeviceId === deviceId
      ) {
        return true;
      }
    }
    return false;
  }

  private static damageDevice(device: Device, faultCode: string, now: number): void {
    device.health = HazardEngine.clamp(
      device.health - SimulationConstants.HAZARD_DEVICE_HEALTH_LOSS,
      1,
      100
    );
    device.enabled = false;
    device.status = DeviceStatus.FAULT;
    device.faultCode = faultCode;
    device.lastUpdatedAt = now;
  }

  private static repairDevice(device: Device, resources: ResourceState, now: number): void {
    device.health = HazardEngine.clamp(
      device.health + SimulationConstants.HAZARD_RECOVERY_HEALTH,
      0,
      100
    );
    device.faultCode = '';
    device.lastUpdatedAt = now;
    if (device.type === DeviceType.GENERATOR) {
      device.enabled = resources.fuel > SimulationConstants.GENERATOR_FUEL_MIN;
    } else {
      device.enabled = resources.power > SimulationConstants.POWER_RESTORE_THRESHOLD;
    }
    device.status = device.enabled ? DeviceStatus.RUNNING : DeviceStatus.IDLE;
  }

  private static setDeviceDisabled(devices: Device[], type: DeviceType, now: number): void {
    for (const device of devices) {
      if (device.type === type) {
        device.enabled = false;
        device.status = DeviceStatus.IDLE;
        device.lastUpdatedAt = now;
      }
    }
  }

  private static setDeviceEnabled(
    devices: Device[],
    type: DeviceType,
    resources: ResourceState,
    now: number
  ): void {
    for (const device of devices) {
      if (device.type !== type || device.status === DeviceStatus.FAULT) {
        continue;
      }
      device.enabled = resources.power > SimulationConstants.POWER_RESTORE_THRESHOLD;
      device.status = device.enabled ? DeviceStatus.RUNNING : DeviceStatus.IDLE;
      device.lastUpdatedAt = now;
    }
  }

  private static findTemperatureDevice(devices: Device[]): number {
    for (let i = 0; i < devices.length; i++) {
      if (
        (devices[i].type === DeviceType.HEATER || devices[i].type === DeviceType.REFRIGERATOR) &&
        devices[i].status === DeviceStatus.RUNNING
      ) {
        return i;
      }
    }
    for (let i = 0; i < devices.length; i++) {
      if (devices[i].type === DeviceType.HEATER || devices[i].type === DeviceType.REFRIGERATOR) {
        return i;
      }
    }
    return -1;
  }

  private static findByType(devices: Device[], type: DeviceType): number {
    for (let i = 0; i < devices.length; i++) {
      if (devices[i].type === type) {
        return i;
      }
    }
    return -1;
  }

  private static findDeviceIndex(devices: Device[], deviceId: string): number {
    for (let i = 0; i < devices.length; i++) {
      if (devices[i].id === deviceId) {
        return i;
      }
    }
    return -1;
  }

  private static cloneDevices(devices: Device[]): Device[] {
    const result: Device[] = [];
    for (const device of devices) {
      result.push({
        id: device.id,
        name: device.name,
        type: device.type,
        enabled: device.enabled,
        powerDrawWatts: device.powerDrawWatts,
        powerOutputWatts: device.powerOutputWatts,
        health: device.health,
        status: device.status,
        faultCode: device.faultCode,
        runtimeSeconds: device.runtimeSeconds,
        lastUpdatedAt: device.lastUpdatedAt
      });
    }
    return result;
  }

  private static cloneEnvironment(environment: EnvironmentState): EnvironmentState {
    return {
      temperature: environment.temperature,
      humidity: environment.humidity,
      oxygen: environment.oxygen,
      co2: environment.co2,
      soilMoisture: environment.soilMoisture,
      updatedAt: environment.updatedAt
    };
  }

  private static cloneResources(resources: ResourceState): ResourceState {
    return {
      power: resources.power,
      powerCapacity: resources.powerCapacity,
      water: resources.water,
      waterCapacity: resources.waterCapacity,
      food: resources.food,
      foodCapacity: resources.foodCapacity,
      fuel: resources.fuel,
      fuelCapacity: resources.fuelCapacity,
      updatedAt: resources.updatedAt
    };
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

  private static failure(
    devices: Device[],
    environment: EnvironmentState,
    resources: ResourceState,
    message: string
  ): HazardTriggerResult {
    return {
      success: false,
      message: message,
      devices: devices,
      environment: environment,
      resources: resources,
      event: null
    };
  }

  private static recoveryFailure(
    devices: Device[],
    environment: EnvironmentState,
    resources: ResourceState,
    message: string
  ): HazardRecoveryResult {
    return {
      success: false,
      message: message,
      devices: devices,
      environment: environment,
      resources: resources,
      resolution: ''
    };
  }
}
