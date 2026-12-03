import { AppLimits } from '../common/constants/AppConstants';
import { SimulationConstants } from '../common/constants/SimulationConstants';
import { AutomationRule } from '../models/AutomationRule';
import { Device } from '../models/Device';
import { DisasterEvent } from '../models/DisasterEvent';
import { EnergyRecord } from '../models/EnergyRecord';
import {
  ComparisonOperator,
  DeviceStatus,
  DeviceType,
  EventSeverity,
  EventStatus,
  EventType,
  LogCategory,
  MetricKey,
  RuleAction,
  RunMode
} from '../models/Enums';
import { EnvironmentState } from '../models/EnvironmentState';
import { ResourceFlow } from '../models/ResourceFlow';
import { ResourceState } from '../models/ResourceState';
import {
  SimulationLogEntry,
  SimulationTickInput,
  SimulationTickResult
} from '../models/SimulationStep';
import { Formatter } from '../utils/Formatter';
import { ActiveHazardResult, HazardEngine } from './HazardEngine';

interface ModeFactors {
  draw: number;
  production: number;
  consumption: number;
  environment: number;
}

interface DeviceStepResult {
  devices: Device[];
  logs: SimulationLogEntry[];
}

interface ResourceStepResult {
  resources: ResourceState;
  flow: ResourceFlow;
  energy: EnergyRecord;
}

interface RuleStepResult {
  devices: Device[];
  rules: AutomationRule[];
  logs: SimulationLogEntry[];
  firedRuleIds: string[];
}

interface EventStepResult {
  events: DisasterEvent[];
  newEvents: DisasterEvent[];
  updatedEvents: DisasterEvent[];
  logs: SimulationLogEntry[];
}

interface ResourceReading {
  metric: MetricKey;
  label: string;
  value: number;
  capacity: number;
  ratio: number;
  unit: string;
  netRate: number;
}

export class SimulationEngine {
  static step(input: SimulationTickInput): SimulationTickResult {
    const factors: ModeFactors = SimulationEngine.modeFactors(input.config.runMode);
    const hazardEffects: ActiveHazardResult = HazardEngine.applyActiveEffects(
      input.events,
      input.devices,
      input.environment,
      input.resources,
      input.simulatedHours,
      input.now
    );
    const environment: EnvironmentState = SimulationEngine.nextEnvironment(
      hazardEffects.environment,
      hazardEffects.devices,
      factors,
      input.simulatedHours,
      input.now
    );
    const deviceStep: DeviceStepResult = SimulationEngine.nextDevices(
      hazardEffects.devices,
      environment,
      hazardEffects.resources,
      factors,
      input.simulatedHours,
      input.now
    );
    const resourceStep: ResourceStepResult = SimulationEngine.nextResources(
      deviceStep.devices,
      hazardEffects.resources,
      factors,
      input.simulatedHours,
      input.now
    );
    const ruleStep: RuleStepResult = SimulationEngine.applyRules(
      deviceStep.devices,
      environment,
      resourceStep.resources,
      input.rules,
      input.config.automationEnabled,
      input.now
    );
    const eventStep: EventStepResult = SimulationEngine.syncEvents(
      input.events,
      environment,
      resourceStep.resources,
      resourceStep.flow,
      ruleStep.devices,
      input.now
    );

    return {
      devices: ruleStep.devices,
      environment: environment,
      resources: resourceStep.resources,
      rules: ruleStep.rules,
      events: eventStep.events,
      newEvents: eventStep.newEvents,
      updatedEvents: eventStep.updatedEvents,
      logs: deviceStep.logs.concat(ruleStep.logs).concat(eventStep.logs),
      energy: resourceStep.energy,
      flow: resourceStep.flow,
      firedRuleIds: ruleStep.firedRuleIds
    };
  }

  private static modeFactors(mode: RunMode): ModeFactors {
    if (mode === RunMode.ECO) {
      return {
        draw: SimulationConstants.POWER_DRAW_ECO,
        production: SimulationConstants.PRODUCTION_ECO,
        consumption: SimulationConstants.CONSUMPTION_ECO,
        environment: SimulationConstants.ENV_EFFECT_ECO
      };
    }
    if (mode === RunMode.EMERGENCY) {
      return {
        draw: SimulationConstants.POWER_DRAW_EMERGENCY,
        production: SimulationConstants.PRODUCTION_EMERGENCY,
        consumption: SimulationConstants.CONSUMPTION_EMERGENCY,
        environment: SimulationConstants.ENV_EFFECT_EMERGENCY
      };
    }
    return { draw: 1, production: 1, consumption: 1, environment: 1 };
  }

  private static nextEnvironment(
    environment: EnvironmentState,
    devices: Device[],
    factors: ModeFactors,
    hours: number,
    now: number
  ): EnvironmentState {
    const heaterOn: boolean = SimulationEngine.hasRunningType(devices, DeviceType.HEATER);
    const coolerOn: boolean = SimulationEngine.hasRunningType(devices, DeviceType.REFRIGERATOR);
    const airOn: boolean = SimulationEngine.hasRunningType(devices, DeviceType.AIR_CIRCULATOR);
    const hydroOn: boolean = SimulationEngine.hasRunningType(devices, DeviceType.HYDROPONICS);
    const generatorOn: boolean = SimulationEngine.hasRunningType(devices, DeviceType.GENERATOR);
    const defenseOn: boolean = SimulationEngine.hasRunningType(devices, DeviceType.DEFENSE);
    const runningCount: number = SimulationEngine.countRunning(devices);

    let temperature: number = environment.temperature;
    const temperatureBase: number = (24 - temperature) * 0.03;
    const coolerEffect: number = coolerOn ? (18 - temperature) * 0.15 * factors.environment : 0;
    const heaterEffect: number = heaterOn ? (28 - temperature) * 0.12 * factors.environment : 0;
    const generatorHeat: number = generatorOn ? 0.1 : 0;
    temperature += (temperatureBase + coolerEffect + heaterEffect + generatorHeat) * hours;

    let humidity: number = environment.humidity;
    humidity += (
      (50 - humidity) * 0.01 +
      (hydroOn ? 0.6 * factors.environment : 0) -
      (airOn ? 0.35 * factors.environment : 0)
    ) * hours;

    let oxygen: number = environment.oxygen;
    oxygen += (
      (21.2 - oxygen) * 0.02 +
      (airOn ? 0.03 * factors.environment : 0) +
      (hydroOn ? 0.02 * factors.environment : 0)
    ) * hours;

    let co2: number = environment.co2;
    co2 += (
      18 +
      (generatorOn ? 6 : 0) +
      (defenseOn ? 2 : 0) +
      runningCount * 0.6 -
      (airOn ? 8 * factors.environment : 0) -
      (hydroOn ? 3 * factors.environment : 0)
    ) * hours;

    let soilMoisture: number = environment.soilMoisture;
    soilMoisture += (
      -0.06 -
      (hydroOn ? 0.25 * factors.environment : 0) +
      (humidity - 50) * 0.005
    ) * hours;

    return {
      temperature: SimulationEngine.round(
        SimulationEngine.clamp(temperature, AppLimits.TEMPERATURE_MIN, AppLimits.TEMPERATURE_MAX),
        2
      ),
      humidity: SimulationEngine.round(
        SimulationEngine.clamp(humidity, AppLimits.HUMIDITY_MIN, AppLimits.HUMIDITY_MAX),
        2
      ),
      oxygen: SimulationEngine.round(
        SimulationEngine.clamp(oxygen, AppLimits.OXYGEN_MIN, AppLimits.OXYGEN_MAX),
        2
      ),
      co2: SimulationEngine.round(
        SimulationEngine.clamp(co2, AppLimits.CO2_MIN, AppLimits.CO2_MAX),
        1
      ),
      soilMoisture: SimulationEngine.round(
        SimulationEngine.clamp(
          soilMoisture,
          AppLimits.SOIL_MOISTURE_MIN,
          AppLimits.SOIL_MOISTURE_MAX
        ),
        2
      ),
      updatedAt: now
    };
  }

  private static nextDevices(
    devices: Device[],
    environment: EnvironmentState,
    resources: ResourceState,
    factors: ModeFactors,
    hours: number,
    now: number
  ): DeviceStepResult {
    const result: Device[] = [];
    const logs: SimulationLogEntry[] = [];
    const environmentOk: boolean = SimulationEngine.environmentIssues(environment).length === 0;

    for (const source of devices) {
      const device: Device = SimulationEngine.cloneDevice(source);
      const previousStatus: DeviceStatus = device.status;

      if (device.status !== DeviceStatus.FAULT) {
        if (!device.enabled) {
          device.status = DeviceStatus.IDLE;
        } else if (device.type === DeviceType.GENERATOR) {
          if (resources.fuel <= SimulationConstants.GENERATOR_FUEL_MIN) {
            device.status = DeviceStatus.IDLE;
            if (previousStatus === DeviceStatus.RUNNING) {
              logs.push({
                category: LogCategory.DEVICE,
                message: `${device.name}燃料耗尽，已停机`,
                detail: `剩余燃料 ${Formatter.number(resources.fuel, 2)} L`
              });
            }
          } else {
            device.status = DeviceStatus.RUNNING;
          }
        } else if (resources.power <= SimulationConstants.POWER_OFF_THRESHOLD) {
          device.status = DeviceStatus.OFFLINE;
          if (previousStatus === DeviceStatus.RUNNING) {
            logs.push({
              category: LogCategory.RESOURCE,
              message: `${device.name}因电力不足停机`,
              detail: `剩余电力 ${Formatter.number(resources.power, 2)} kWh`
            });
          }
        } else if (
          previousStatus === DeviceStatus.OFFLINE &&
          resources.power < SimulationConstants.POWER_RESTORE_THRESHOLD
        ) {
          device.status = DeviceStatus.OFFLINE;
        } else {
          device.status = DeviceStatus.RUNNING;
          if (previousStatus === DeviceStatus.OFFLINE) {
            logs.push({
              category: LogCategory.RESOURCE,
              message: `${device.name}已恢复供电`,
              detail: `剩余电力 ${Formatter.number(resources.power, 2)} kWh`
            });
          }
        }
      }

      if (device.status === DeviceStatus.RUNNING) {
        let wear: number = SimulationConstants.WEAR_BASE_PER_HOUR +
          device.powerDrawWatts / 1000 * SimulationConstants.WEAR_LOAD_FACTOR;
        if (!environmentOk) {
          wear += SimulationConstants.ENV_STRESS_WEAR;
        }
        device.health = SimulationEngine.clamp(
          device.health - wear * hours * factors.draw,
          0,
          100
        );
        device.runtimeSeconds += Math.round(hours * 3600);
        if (device.health <= SimulationConstants.DEVICE_FAULT_HEALTH) {
          device.status = DeviceStatus.FAULT;
          device.enabled = false;
          device.faultCode = 'E-09 健康度耗尽';
          logs.push({
            category: LogCategory.DEVICE,
            message: `${device.name}健康度耗尽，已进入故障状态`,
            detail: `健康度 ${Formatter.number(device.health, 1)}%`
          });
        }
      } else if (device.status === DeviceStatus.IDLE) {
        device.health = SimulationEngine.clamp(
          device.health + SimulationConstants.IDLE_RECOVERY_PER_HOUR * hours,
          0,
          100
        );
      }

      device.health = SimulationEngine.round(device.health, 1);
      device.lastUpdatedAt = now;
      result.push(device);
    }

    return { devices: result, logs: logs };
  }

  private static nextResources(
    devices: Device[],
    resources: ResourceState,
    factors: ModeFactors,
    hours: number,
    now: number
  ): ResourceStepResult {
    let powerProducedKw: number = 0;
    let powerConsumedKw: number = 0;
    let waterProduced: number = 0;
    let waterConsumed: number = SimulationConstants.BASE_WATER_PER_HOUR * factors.consumption;
    let foodProduced: number = 0;
    let foodConsumed: number = SimulationConstants.BASE_FOOD_PER_HOUR * factors.consumption;
    let fuelConsumed: number = 0;

    for (const device of devices) {
      if (device.status !== DeviceStatus.RUNNING) {
        continue;
      }
      powerConsumedKw += device.powerDrawWatts / 1000 * factors.draw;
      if (device.type === DeviceType.GENERATOR && resources.fuel > SimulationConstants.GENERATOR_FUEL_MIN) {
        powerProducedKw += device.powerOutputWatts / 1000 * factors.production;
        fuelConsumed += SimulationConstants.GENERATOR_FUEL_RATE * factors.consumption;
      } else if (device.type === DeviceType.WATER_PURIFIER) {
        waterProduced += SimulationConstants.WATER_PURIFIER_RATE * factors.production;
      } else if (device.type === DeviceType.HYDROPONICS) {
        waterConsumed += SimulationConstants.HYDROPONICS_WATER_RATE * factors.consumption;
        foodProduced += SimulationConstants.HYDROPONICS_FOOD_RATE * factors.production;
      }
    }

    const producedKwh: number = powerProducedKw * hours;
    const consumedKwh: number = powerConsumedKw * hours;
    const power: number = SimulationEngine.round(
      SimulationEngine.clamp(
        resources.power + producedKwh - consumedKwh,
        0,
        resources.powerCapacity
      ),
      2
    );
    const water: number = SimulationEngine.round(
      SimulationEngine.clamp(
        resources.water + (waterProduced - waterConsumed) * hours,
        0,
        resources.waterCapacity
      ),
      2
    );
    const food: number = SimulationEngine.round(
      SimulationEngine.clamp(
        resources.food + (foodProduced - foodConsumed) * hours,
        0,
        resources.foodCapacity
      ),
      2
    );
    const fuel: number = SimulationEngine.round(
      SimulationEngine.clamp(
        resources.fuel - fuelConsumed * hours,
        0,
        resources.fuelCapacity
      ),
      2
    );

    const flow: ResourceFlow = {
      powerProduced: SimulationEngine.round(powerProducedKw, 2),
      powerConsumed: SimulationEngine.round(powerConsumedKw, 2),
      waterProduced: SimulationEngine.round(waterProduced, 2),
      waterConsumed: SimulationEngine.round(waterConsumed, 2),
      foodProduced: SimulationEngine.round(foodProduced, 2),
      foodConsumed: SimulationEngine.round(foodConsumed, 2),
      fuelConsumed: SimulationEngine.round(fuelConsumed, 2)
    };
    const energy: EnergyRecord = {
      id: 0,
      producedKwh: SimulationEngine.round(producedKwh, 3),
      consumedKwh: SimulationEngine.round(consumedKwh, 3),
      netKwh: SimulationEngine.round(producedKwh - consumedKwh, 3),
      batteryLevel: power,
      recordedAt: now
    };
    return {
      resources: {
        power: power,
        powerCapacity: resources.powerCapacity,
        water: water,
        waterCapacity: resources.waterCapacity,
        food: food,
        foodCapacity: resources.foodCapacity,
        fuel: fuel,
        fuelCapacity: resources.fuelCapacity,
        updatedAt: now
      },
      flow: flow,
      energy: energy
    };
  }

  private static applyRules(
    inputDevices: Device[],
    environment: EnvironmentState,
    resources: ResourceState,
    inputRules: AutomationRule[],
    automationEnabled: boolean,
    now: number
  ): RuleStepResult {
    const devices: Device[] = SimulationEngine.cloneDevices(inputDevices);
    const rules: AutomationRule[] = SimulationEngine.cloneRules(inputRules);
    const logs: SimulationLogEntry[] = [];
    const firedRuleIds: string[] = [];
    if (!automationEnabled) {
      return { devices: devices, rules: rules, logs: logs, firedRuleIds: firedRuleIds };
    }

    const order: number[] = [];
    for (let i = 0; i < rules.length; i++) {
      order.push(i);
    }
    order.sort((left: number, right: number): number => {
      const leftRule: AutomationRule = rules[left];
      const rightRule: AutomationRule = rules[right];
      if (leftRule.priority !== rightRule.priority) {
        return leftRule.priority - rightRule.priority;
      }
      return leftRule.createdAt - rightRule.createdAt;
    });

    for (const index of order) {
      const rule: AutomationRule = rules[index];
      if (!rule.enabled) {
        continue;
      }
      if (
        rule.lastTriggeredAt > 0 &&
        now - rule.lastTriggeredAt < rule.cooldownSeconds * 1000
      ) {
        continue;
      }
      const value: number = SimulationEngine.metricValue(rule.metric, environment, resources);
      if (!SimulationEngine.matches(value, rule.compareOperator, rule.threshold)) {
        continue;
      }
      const targetIndex: number = SimulationEngine.findDeviceIndex(devices, rule.targetDeviceId);
      if (targetIndex < 0) {
        continue;
      }
      const target: Device = devices[targetIndex];
      if (target.status === DeviceStatus.FAULT) {
        continue;
      }
      const desiredEnabled: boolean = rule.ruleAction === RuleAction.TURN_ON;
      if (target.enabled === desiredEnabled) {
        continue;
      }
      if (desiredEnabled && !SimulationEngine.canStart(target, resources)) {
        continue;
      }

      const updatedTarget: Device = SimulationEngine.cloneDevice(target);
      updatedTarget.enabled = desiredEnabled;
      updatedTarget.status = desiredEnabled ? DeviceStatus.RUNNING : DeviceStatus.IDLE;
      updatedTarget.lastUpdatedAt = now;
      if (desiredEnabled) {
        updatedTarget.faultCode = '';
      }
      devices[targetIndex] = updatedTarget;

      const updatedRule: AutomationRule = {
        id: rule.id,
        name: rule.name,
        metric: rule.metric,
        compareOperator: rule.compareOperator,
        threshold: rule.threshold,
        targetDeviceId: rule.targetDeviceId,
        ruleAction: rule.ruleAction,
        priority: rule.priority,
        cooldownSeconds: rule.cooldownSeconds,
        enabled: rule.enabled,
        lastTriggeredAt: now,
        triggerCount: rule.triggerCount + 1,
        createdAt: rule.createdAt
      };
      rules[index] = updatedRule;
      firedRuleIds.push(rule.id);
      logs.push({
        category: LogCategory.AUTOMATION,
        message: `规则「${rule.name}」已触发`,
        detail: `${Formatter.metricLabel(rule.metric)} ${Formatter.metricValue(rule.metric, value)}，目标 ${target.name}`
      });
    }

    return { devices: devices, rules: rules, logs: logs, firedRuleIds: firedRuleIds };
  }

  private static syncEvents(
    inputEvents: DisasterEvent[],
    environment: EnvironmentState,
    resources: ResourceState,
    flow: ResourceFlow,
    devices: Device[],
    now: number
  ): EventStepResult {
    const events: DisasterEvent[] = SimulationEngine.cloneEvents(inputEvents);
    const newEvents: DisasterEvent[] = [];
    const updatedEvents: DisasterEvent[] = [];
    const logs: SimulationLogEntry[] = [];

    const issues: string[] = SimulationEngine.environmentIssues(environment);
    const activeEnvironment: DisasterEvent | null = SimulationEngine.findActiveEvent(
      events,
      EventType.ENVIRONMENT_ANOMALY,
      ''
    );
    if (issues.length > 0) {
      const severity: EventSeverity = SimulationEngine.environmentSeverity(environment);
      const description: string = `${issues.join('、')}超出安全范围`;
      if (activeEnvironment === null) {
        SimulationEngine.addEvent(
          events,
          newEvents,
          logs,
          EventType.ENVIRONMENT_ANOMALY,
          '生命维持系统异常',
          description,
          severity,
          '',
          now
        );
      } else if (
        activeEnvironment.severity !== severity ||
        activeEnvironment.description !== description
      ) {
        activeEnvironment.description = description;
        activeEnvironment.severity = severity;
        updatedEvents.push(SimulationEngine.cloneEvent(activeEnvironment));
      }
    } else if (activeEnvironment !== null) {
      SimulationEngine.resolveEvent(
        activeEnvironment,
        updatedEvents,
        logs,
        now,
        '环境指标恢复至安全范围，系统自动关闭'
      );
    }

    const readings: ResourceReading[] = SimulationEngine.resourceReadings(resources, flow);
    for (const reading of readings) {
      const affectedId: string = `resource:${reading.metric}`;
      const active: DisasterEvent | null = SimulationEngine.findActiveEvent(
        events,
        EventType.RESOURCE_SHORTAGE,
        affectedId
      );
      if (reading.ratio <= SimulationConstants.LOW_RESOURCE_ENTER) {
        const severity: EventSeverity = reading.ratio <= SimulationConstants.RESOURCE_CRITICAL
          ? EventSeverity.CRITICAL : EventSeverity.WARNING;
        const description: string =
          `剩余 ${Formatter.number(reading.value, 1)} / ${Formatter.number(reading.capacity, 1)} ${reading.unit}，` +
          Formatter.sustain(reading.netRate < 0 ? reading.value / -reading.netRate : -1);
        if (active === null) {
          SimulationEngine.addEvent(
            events,
            newEvents,
            logs,
            EventType.RESOURCE_SHORTAGE,
            `${reading.label}储备不足`,
            description,
            severity,
            affectedId,
            now
          );
        } else if (active.severity !== severity || active.description !== description) {
          active.severity = severity;
          active.description = description;
          updatedEvents.push(SimulationEngine.cloneEvent(active));
        }
      } else if (reading.ratio >= SimulationConstants.LOW_RESOURCE_EXIT && active !== null) {
        SimulationEngine.resolveEvent(
          active,
          updatedEvents,
          logs,
          now,
          '资源恢复至安全阈值，系统自动关闭'
        );
      }
    }

    for (const event of events) {
      if (event.type !== EventType.DEVICE_FAULT || event.status !== EventStatus.ACTIVE) {
        continue;
      }
      const deviceIndex: number = SimulationEngine.findDeviceIndex(devices, event.affectedDeviceId);
      if (deviceIndex < 0 || devices[deviceIndex].status !== DeviceStatus.FAULT) {
        SimulationEngine.resolveEvent(
          event,
          updatedEvents,
          logs,
          now,
          '设备已恢复，系统自动关闭'
        );
      }
    }

    for (const event of events) {
      if (
        event.status !== EventStatus.ACTIVE ||
        !SimulationEngine.isDeviceHazardEvent(event.type)
      ) {
        continue;
      }
      const deviceIndex: number = SimulationEngine.findDeviceIndex(devices, event.affectedDeviceId);
      if (deviceIndex < 0 || devices[deviceIndex].status !== DeviceStatus.FAULT) {
        SimulationEngine.resolveEvent(
          event,
          updatedEvents,
          logs,
          now,
          '受影响设备已恢复，灾害解除'
        );
      }
    }

    for (const device of devices) {
      if (device.status !== DeviceStatus.FAULT) {
        continue;
      }
      if (HazardEngine.hasActiveHazardForDevice(events, device.id)) {
        continue;
      }
      const active: DisasterEvent | null = SimulationEngine.findActiveEvent(
        events,
        EventType.DEVICE_FAULT,
        device.id
      );
      if (active === null) {
        SimulationEngine.addEvent(
          events,
          newEvents,
          logs,
          EventType.DEVICE_FAULT,
          `${device.name}故障`,
          device.faultCode.length > 0 ? device.faultCode : '设备进入故障状态，需要检修',
          SimulationEngine.deviceFaultSeverity(device),
          device.id,
          now
        );
      }
    }

    return {
      events: events,
      newEvents: newEvents,
      updatedEvents: updatedEvents,
      logs: logs
    };
  }

  private static addEvent(
    events: DisasterEvent[],
    newEvents: DisasterEvent[],
    logs: SimulationLogEntry[],
    type: EventType,
    title: string,
    description: string,
    severity: EventSeverity,
    affectedDeviceId: string,
    now: number
  ): void {
    const event: DisasterEvent = {
      id: `evt-sim-${type}-${affectedDeviceId}-${now}-${events.length + 1}`,
      type: type,
      title: title,
      description: description,
      severity: severity,
      status: EventStatus.ACTIVE,
      startedAt: now,
      resolvedAt: 0,
      affectedDeviceId: affectedDeviceId,
      resolution: ''
    };
    events.push(event);
    newEvents.push(SimulationEngine.cloneEvent(event));
    logs.push({
      category: LogCategory.EVENT,
      message: `新增系统事件：${title}`,
      detail: description
    });
  }

  private static resolveEvent(
    event: DisasterEvent,
    updatedEvents: DisasterEvent[],
    logs: SimulationLogEntry[],
    now: number,
    resolution: string
  ): void {
    event.status = EventStatus.RESOLVED;
    event.resolvedAt = now;
    event.resolution = resolution;
    updatedEvents.push(SimulationEngine.cloneEvent(event));
    logs.push({
      category: LogCategory.EVENT,
      message: `系统事件已恢复：${event.title}`,
      detail: resolution
    });
  }

  private static isDeviceHazardEvent(type: EventType): boolean {
    return type === EventType.GENERATOR_FAILURE ||
      type === EventType.WATER_SYSTEM_FAILURE ||
      type === EventType.AIR_CIRCULATION_FAILURE ||
      type === EventType.TEMPERATURE_CONTROL_FAILURE;
  }

  private static resourceReadings(resources: ResourceState, flow: ResourceFlow): ResourceReading[] {
    return [
      {
        metric: MetricKey.POWER,
        label: '电力',
        value: resources.power,
        capacity: resources.powerCapacity,
        ratio: SimulationEngine.ratio(resources.power, resources.powerCapacity),
        unit: 'kWh',
        netRate: flow.powerProduced - flow.powerConsumed
      },
      {
        metric: MetricKey.WATER,
        label: '水源',
        value: resources.water,
        capacity: resources.waterCapacity,
        ratio: SimulationEngine.ratio(resources.water, resources.waterCapacity),
        unit: 'L',
        netRate: flow.waterProduced - flow.waterConsumed
      },
      {
        metric: MetricKey.FOOD,
        label: '食物',
        value: resources.food,
        capacity: resources.foodCapacity,
        ratio: SimulationEngine.ratio(resources.food, resources.foodCapacity),
        unit: 'kg',
        netRate: flow.foodProduced - flow.foodConsumed
      },
      {
        metric: MetricKey.FUEL,
        label: '燃料',
        value: resources.fuel,
        capacity: resources.fuelCapacity,
        ratio: SimulationEngine.ratio(resources.fuel, resources.fuelCapacity),
        unit: 'L',
        netRate: -flow.fuelConsumed
      }
    ];
  }

  private static environmentIssues(environment: EnvironmentState): string[] {
    const issues: string[] = [];
    if (environment.temperature < 10 || environment.temperature > 30) {
      issues.push('温度');
    }
    if (environment.humidity < 30 || environment.humidity > 70) {
      issues.push('湿度');
    }
    if (environment.oxygen < 19.5 || environment.oxygen > 22) {
      issues.push('氧气浓度');
    }
    if (environment.co2 > 1200) {
      issues.push('二氧化碳浓度');
    }
    if (environment.soilMoisture < 30 || environment.soilMoisture > 80) {
      issues.push('土壤湿度');
    }
    return issues;
  }

  private static environmentSeverity(environment: EnvironmentState): EventSeverity {
    if (
      environment.temperature < 5 ||
      environment.temperature > 38 ||
      environment.oxygen < 18 ||
      environment.co2 > 2000
    ) {
      return EventSeverity.CRITICAL;
    }
    return EventSeverity.WARNING;
  }

  private static deviceFaultSeverity(device: Device): EventSeverity {
    if (
      device.type === DeviceType.GENERATOR ||
      device.type === DeviceType.AIR_CIRCULATOR ||
      device.type === DeviceType.WATER_PURIFIER
    ) {
      return EventSeverity.CRITICAL;
    }
    return EventSeverity.WARNING;
  }

  private static metricValue(
    metric: MetricKey,
    environment: EnvironmentState,
    resources: ResourceState
  ): number {
    switch (metric) {
      case MetricKey.TEMPERATURE:
        return environment.temperature;
      case MetricKey.HUMIDITY:
        return environment.humidity;
      case MetricKey.OXYGEN:
        return environment.oxygen;
      case MetricKey.CO2:
        return environment.co2;
      case MetricKey.SOIL_MOISTURE:
        return environment.soilMoisture;
      case MetricKey.POWER:
        return resources.power;
      case MetricKey.WATER:
        return resources.water;
      case MetricKey.FOOD:
        return resources.food;
      case MetricKey.FUEL:
        return resources.fuel;
      default:
        return 0;
    }
  }

  private static matches(value: number, operator: ComparisonOperator, threshold: number): boolean {
    switch (operator) {
      case ComparisonOperator.GT:
        return value > threshold;
      case ComparisonOperator.GTE:
        return value >= threshold;
      case ComparisonOperator.LT:
        return value < threshold;
      case ComparisonOperator.LTE:
        return value <= threshold;
      case ComparisonOperator.EQ:
        return Math.abs(value - threshold) < 0.001;
      default:
        return false;
    }
  }

  private static canStart(device: Device, resources: ResourceState): boolean {
    if (device.type === DeviceType.GENERATOR) {
      return resources.fuel > SimulationConstants.GENERATOR_FUEL_MIN;
    }
    if (device.type === DeviceType.HYDROPONICS) {
      return resources.power > SimulationConstants.POWER_RESTORE_THRESHOLD &&
        resources.water > 1;
    }
    return resources.power > SimulationConstants.POWER_RESTORE_THRESHOLD;
  }

  private static hasRunningType(devices: Device[], type: DeviceType): boolean {
    for (const device of devices) {
      if (device.type === type && device.status === DeviceStatus.RUNNING) {
        return true;
      }
    }
    return false;
  }

  private static countRunning(devices: Device[]): number {
    let count: number = 0;
    for (const device of devices) {
      if (device.status === DeviceStatus.RUNNING) {
        count += 1;
      }
    }
    return count;
  }

  private static findActiveEvent(
    events: DisasterEvent[],
    type: EventType,
    affectedDeviceId: string
  ): DisasterEvent | null {
    for (const event of events) {
      if (
        event.type === type &&
        event.status === EventStatus.ACTIVE &&
        event.affectedDeviceId === affectedDeviceId
      ) {
        return event;
      }
    }
    return null;
  }

  private static findDeviceIndex(devices: Device[], deviceId: string): number {
    for (let i = 0; i < devices.length; i++) {
      if (devices[i].id === deviceId) {
        return i;
      }
    }
    return -1;
  }

  private static ratio(value: number, capacity: number): number {
    if (capacity <= 0) {
      return 0;
    }
    return SimulationEngine.clamp(value / capacity, 0, 1);
  }

  private static cloneDevice(device: Device): Device {
    return {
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
    };
  }

  private static cloneDevices(devices: Device[]): Device[] {
    const result: Device[] = [];
    for (const device of devices) {
      result.push(SimulationEngine.cloneDevice(device));
    }
    return result;
  }

  private static cloneRules(rules: AutomationRule[]): AutomationRule[] {
    const result: AutomationRule[] = [];
    for (const rule of rules) {
      result.push({
        id: rule.id,
        name: rule.name,
        metric: rule.metric,
        compareOperator: rule.compareOperator,
        threshold: rule.threshold,
        targetDeviceId: rule.targetDeviceId,
        ruleAction: rule.ruleAction,
        priority: rule.priority,
        cooldownSeconds: rule.cooldownSeconds,
        enabled: rule.enabled,
        lastTriggeredAt: rule.lastTriggeredAt,
        triggerCount: rule.triggerCount,
        createdAt: rule.createdAt
      });
    }
    return result;
  }

  private static cloneEvent(event: DisasterEvent): DisasterEvent {
    return {
      id: event.id,
      type: event.type,
      title: event.title,
      description: event.description,
      severity: event.severity,
      status: event.status,
      startedAt: event.startedAt,
      resolvedAt: event.resolvedAt,
      affectedDeviceId: event.affectedDeviceId,
      resolution: event.resolution
    };
  }

  private static cloneEvents(events: DisasterEvent[]): DisasterEvent[] {
    const result: DisasterEvent[] = [];
    for (const event of events) {
      result.push(SimulationEngine.cloneEvent(event));
    }
    return result;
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
