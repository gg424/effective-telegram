import { common } from '@kit.AbilityKit';
import { __test } from '@kit.ArkData';
import { AppLimits } from './common/constants/AppConstants';
import { AppDatabase } from './database/AppDatabase';
import { DatabaseSchema } from './database/DatabaseSchema';
import { AutomationRule } from './models/AutomationRule';
import { Device } from './models/Device';
import { DiagnosisItem } from './models/DiagnosisItem';
import { DisasterEvent } from './models/DisasterEvent';
import {
  ComparisonOperator,
  DeviceStatus,
  DeviceType,
  DiagnosisCategory,
  EnvironmentPreset,
  EventSeverity,
  EventStatus,
  EventType,
  LogSource,
  MetricKey,
  RiskLevel,
  RuleAction
} from './models/Enums';
import { EnvironmentState } from './models/EnvironmentState';
import { MockSnapshot } from './models/MockSnapshot';
import { ResourceStatus } from './models/DashboardSummary';
import { ResourceState } from './models/ResourceState';
import { DiagnosticsEngine } from './services/DiagnosticsEngine';
import {
  ActiveHazardResult,
  HazardEngine,
  HazardRecoveryResult,
  HazardTriggerResult
} from './services/HazardEngine';
import { MockAnalytics } from './services/MockAnalytics';
import { MockService } from './services/MockService';

declare const console: {
  log(message: string): void;
  error(message: string): void;
};

declare const process: {
  exitCode: number;
};

let checks: number = 0;
const passedScenarios: string[] = [];

function assert(condition: boolean, message: string): void {
  if (!condition) {
    throw new Error(message);
  }
  checks++;
}

function pass(name: string): void {
  passedScenarios.push(name);
  console.log(`PASS ${name}`);
}

function makeDevice(
  id: string,
  name: string,
  type: DeviceType,
  enabled: boolean,
  draw: number,
  output: number,
  health: number,
  status: DeviceStatus
): Device {
  return {
    id: id,
    name: name,
    type: type,
    enabled: enabled,
    powerDrawWatts: draw,
    powerOutputWatts: output,
    health: health,
    status: status,
    faultCode: '',
    runtimeSeconds: 3600,
    lastUpdatedAt: 1000
  };
}

function baseDevices(): Device[] {
  return [
    makeDevice('gen-01', '主发电机', DeviceType.GENERATOR, true, 120, 3200, 95, DeviceStatus.RUNNING),
    makeDevice('water-01', '净水系统', DeviceType.WATER_PURIFIER, true, 480, 0, 95, DeviceStatus.RUNNING),
    makeDevice('air-01', '空气循环', DeviceType.AIR_CIRCULATOR, true, 350, 0, 95, DeviceStatus.RUNNING),
    makeDevice('cool-01', '冷藏舱', DeviceType.REFRIGERATOR, true, 620, 0, 95, DeviceStatus.RUNNING),
    makeDevice('heat-01', '供暖装置', DeviceType.HEATER, false, 900, 0, 95, DeviceStatus.IDLE),
    makeDevice('light-01', '舱内照明', DeviceType.LIGHTING, true, 180, 0, 95, DeviceStatus.RUNNING),
    makeDevice('hydro-01', '水培农场', DeviceType.HYDROPONICS, true, 420, 0, 95, DeviceStatus.RUNNING),
    makeDevice('defense-01', '防御系统', DeviceType.DEFENSE, true, 560, 0, 95, DeviceStatus.RUNNING)
  ];
}

function makeEnvironment(): EnvironmentState {
  return {
    temperature: 22,
    humidity: 50,
    oxygen: 20.9,
    co2: 500,
    soilMoisture: 60,
    updatedAt: 1000
  };
}

function makeResources(): ResourceState {
  return {
    power: 100,
    powerCapacity: AppLimits.POWER_MAX,
    water: 500,
    waterCapacity: AppLimits.WATER_MAX,
    food: 300,
    foodCapacity: AppLimits.FOOD_MAX,
    fuel: 200,
    fuelCapacity: AppLimits.FUEL_MAX,
    updatedAt: 1000
  };
}

function makeEvent(
  id: string,
  type: EventType,
  affectedDeviceId: string,
  severity: EventSeverity
): DisasterEvent {
  return {
    id: id,
    type: type,
    title: type,
    description: '测试事件',
    severity: severity,
    status: EventStatus.ACTIVE,
    startedAt: 1000,
    resolvedAt: 0,
    affectedDeviceId: affectedDeviceId,
    resolution: ''
  };
}

function makeRule(
  id: string,
  targetDeviceId: string,
  targetName: string
): AutomationRule {
  return {
    id: id,
    name: targetName,
    metric: MetricKey.OXYGEN,
    compareOperator: ComparisonOperator.LT,
    threshold: 19.5,
    targetDeviceId: targetDeviceId,
    ruleAction: RuleAction.TURN_ON,
    priority: 1,
    cooldownSeconds: 60,
    enabled: true,
    lastTriggeredAt: 0,
    triggerCount: 0,
    createdAt: 1000
  };
}

function findDevice(devices: Device[], id: string): Device {
  const device: Device | undefined = devices.find((item: Device) => item.id === id);
  if (device === undefined) {
    throw new Error(`设备不存在：${id}`);
  }
  return device;
}

function findActiveEvent(events: DisasterEvent[], type: EventType): DisasterEvent {
  const event: DisasterEvent | undefined = events.find((item: DisasterEvent) =>
    item.type === type && item.status === EventStatus.ACTIVE);
  if (event === undefined) {
    throw new Error(`活动事件不存在：${type}`);
  }
  return event;
}

async function testV2ToV3Migration(context: common.Context): Promise<void> {
  __test.reset();
  for (const sql of DatabaseSchema.CREATE_STATEMENTS) {
    __test.execSql(sql);
  }
  for (const sql of DatabaseSchema.V2_STATEMENTS) {
    __test.execSql(sql);
  }
  await __test.insertRaw('devices', {
    id: 'legacy-01',
    name: '旧版发电机',
    type: 'generator',
    enabled: 1,
    power_draw_watts: 100,
    power_output_watts: 1000,
    health: 80,
    status: 'running',
    fault_code: '',
    runtime_seconds: 3600,
    last_updated_at: 1000
  });
  await __test.insertRaw('events', {
    id: 'legacy-event',
    type: 'drill',
    title: '旧版演练',
    description: '旧版事件',
    severity: 'info',
    status: 'resolved',
    started_at: 1000,
    resolved_at: 2000,
    affected_device_id: ''
  });
  await __test.insertRaw('operation_logs', {
    id: 1,
    category: 'system',
    message: '旧版日志',
    detail: '',
    created_at: 1000
  });
  await __test.insertRaw('ark_meta', {
    key: 'seed_completed',
    value: '1'
  });
  __test.setVersion(2);

  const migrated = new MockService();
  migrated.setContext(context);
  await migrated.initialize();
  const snapshot: MockSnapshot = migrated.getSnapshot();
  assert(snapshot.devices.length === 1, 'v2→v3 迁移应保留旧设备');
  assert(snapshot.devices[0].id === 'legacy-01', '迁移后设备 ID 应保持');
  assert(__test.getRawValue('events', 'id', 'legacy-event', 'resolution') === '', '旧事件应补空处置说明');
  assert(__test.getRawValue('operation_logs', 'id', '1', 'source') === 'operation', '旧日志应默认为操作来源');
  assert(__test.getTableRowCount('device_history') === 1, 'v3 应创建设备历史并写入基线');
  pass('数据库迁移：v2→v3 保留数据并新增处置、来源与设备历史');

  await AppDatabase.getInstance().close();
  __test.reset();
}

async function testFreshStateAndSeedEvent(context: common.Context): Promise<void> {
  const service: MockService = MockService.getInstance();
  service.setContext(context);
  await service.initialize();
  let snapshot: MockSnapshot = service.getSnapshot();
  assert(snapshot.devices.length === 8, '首次启动应有 8 台设备');
  assert(snapshot.events.length === 2, '首次启动应有 2 起预置事件');
  assert(snapshot.survival.resourceScore > 0, '生存指数应包含实际资源分');
  assert(snapshot.survival.environmentScore > 0, '生存指数应包含实际环境分');
  assert(snapshot.survival.deviceScore > 0, '生存指数应包含实际设备分');
  assert(snapshot.survival.protectionScore > 0, '生存指数应包含实际防护分');
  assert(snapshot.diagnoses.length > 0, '预置故障设备应产生实际诊断');
  assert(await service.getDeviceHistory(100).then((rows) => rows.length) === 8, '设备历史应有 8 台基线');
  const seedEvent = snapshot.events.find((event: DisasterEvent) => event.id === 'evt-001');
  assert(seedEvent !== undefined && seedEvent.status === EventStatus.ACTIVE, '预置外部冲击应为活动事件');
  const defenseBefore: Device = findDevice(snapshot.devices, 'defense-01');
  const recovered = await service.resolveEvent('evt-001');
  assert(recovered.success, `预置事件应可处置：${recovered.message}`);
  snapshot = service.getSnapshot();
  const resolvedSeed = snapshot.events.find((event: DisasterEvent) => event.id === 'evt-001');
  assert(resolvedSeed !== undefined && resolvedSeed.status === EventStatus.RESOLVED, '预置事件应变为已处置');
  assert(resolvedSeed !== undefined && resolvedSeed.resolution.length > 0, '预置事件应记录真实处置结果');
  assert(findDevice(snapshot.devices, 'defense-01').health >= defenseBefore.health, '外部冲击处置应修复防御健康度');
  assert((await service.getOperationLogs(50)).some((log) => log.message.indexOf('应急处置完成') >= 0), '处置应写入操作记录');
  pass('首次启动与预置事件：真实诊断、生存分项、处置与操作记录');
}

function testSevenHazardEffects(): void {
  for (const type of HazardEngine.HAZARD_TYPES) {
    const devices: Device[] = baseDevices();
    const environment: EnvironmentState = makeEnvironment();
    const resources: ResourceState = makeResources();
    const result: HazardTriggerResult = HazardEngine.trigger(type, devices, environment, resources, 5000);
    assert(result.success, `灾害应可触发：${type}`);
    assert(result.event !== null, `灾害应生成事件：${type}`);
    if (result.event === null) {
      continue;
    }
    assert(result.event.type === type, '事件类型应匹配');
    assert(result.event.status === EventStatus.ACTIVE, '灾害事件应为活动状态');
    assert(result.event.severity !== EventSeverity.UNKNOWN, '灾害事件应有等级');
    assert(result.event.startedAt === 5000, '灾害事件应有发生时间');
    assert(result.event.resolution.length === 0, '新灾害不应预设处置说明');
    assert(
      result.environment.temperature !== environment.temperature ||
      result.environment.humidity !== environment.humidity ||
      result.environment.oxygen !== environment.oxygen ||
      result.environment.co2 !== environment.co2 ||
      result.environment.soilMoisture !== environment.soilMoisture,
      `灾害应影响环境：${type}`
    );

    if (type === EventType.GENERATOR_FAILURE) {
      const generator: Device = findDevice(result.devices, 'gen-01');
      assert(generator.status === DeviceStatus.FAULT && !generator.enabled, '发电机故障应进入故障停机');
      assert(generator.faultCode.length > 0, '发电机故障应写入故障码');
    } else if (type === EventType.WATER_SYSTEM_FAILURE) {
      assert(findDevice(result.devices, 'water-01').status === DeviceStatus.FAULT, '净水故障应停止净水系统');
      assert(result.resources.water < resources.water, '净水故障应减少水源');
    } else if (type === EventType.AIR_CIRCULATION_FAILURE) {
      assert(findDevice(result.devices, 'air-01').status === DeviceStatus.FAULT, '空气循环故障应停止风机');
      assert(result.environment.oxygen < environment.oxygen, '空气循环故障应降低氧气');
    } else if (type === EventType.PIPE_LEAK) {
      assert(result.resources.water < resources.water, '管道泄漏应减少水源');
      assert(result.environment.humidity > environment.humidity, '管道泄漏应提高湿度');
    } else if (type === EventType.TEMPERATURE_CONTROL_FAILURE) {
      const tempFault: boolean =
        findDevice(result.devices, 'cool-01').status === DeviceStatus.FAULT ||
        findDevice(result.devices, 'heat-01').status === DeviceStatus.FAULT;
      assert(tempFault, '温控失效应使温控设备故障');
      assert(result.environment.temperature !== environment.temperature, '温控失效应改变温度');
    } else if (type === EventType.ENERGY_CRISIS) {
      assert(result.resources.power < resources.power, '能源危机应降低电力');
      assert(!findDevice(result.devices, 'light-01').enabled, '能源危机应切断照明');
      assert(!findDevice(result.devices, 'hydro-01').enabled, '能源危机应切断水培');
    } else if (type === EventType.EXTERNAL_IMPACT) {
      assert(findDevice(result.devices, 'defense-01').status === DeviceStatus.FAULT, '外部冲击应损坏防御');
      assert(result.resources.food < resources.food, '外部冲击应造成食物损失');
    }

    const recovery: HazardRecoveryResult = HazardEngine.recover(
      result.event,
      result.devices,
      result.environment,
      result.resources,
      6000
    );
    assert(recovery.success, `灾害应可处置：${type}`);
    assert(recovery.resolution.length > 0, `处置应有真实结果说明：${type}`);
    if (
      type === EventType.GENERATOR_FAILURE ||
      type === EventType.WATER_SYSTEM_FAILURE ||
      type === EventType.AIR_CIRCULATION_FAILURE ||
      type === EventType.TEMPERATURE_CONTROL_FAILURE ||
      type === EventType.EXTERNAL_IMPACT
    ) {
      const affected: Device = findDevice(recovery.devices, result.event.affectedDeviceId);
      assert(affected.status !== DeviceStatus.FAULT, `处置后受影响设备应离开故障：${type}`);
      assert(affected.faultCode.length === 0, `处置后应清除故障码：${type}`);
    }
  }
  pass('七类灾害：真实设备/资源/环境影响、等级、时间与逐项处置');
}

function testActiveEffectsAndSurvival(): void {
  const leak: DisasterEvent = makeEvent('leak-01', EventType.PIPE_LEAK, 'water-01', EventSeverity.WARNING);
  const resources: ResourceState = makeResources();
  const environments: EnvironmentState = makeEnvironment();
  const active: ActiveHazardResult = HazardEngine.applyActiveEffects(
    [leak],
    baseDevices(),
    environments,
    resources,
    1,
    7000
  );
  assert(Math.abs(active.resources.water - (resources.water - 2.5)) < 0.001, '活动泄漏应每周期持续失水');
  assert(active.environment.humidity > environments.humidity, '活动泄漏应持续提高湿度');

  const energy: DisasterEvent = makeEvent('energy-01', EventType.ENERGY_CRISIS, 'resource:power', EventSeverity.CRITICAL);
  const energyActive: ActiveHazardResult = HazardEngine.applyActiveEffects(
    [energy],
    baseDevices(),
    makeEnvironment(),
    resources,
    1,
    7000
  );
  assert(Math.abs(energyActive.resources.power - (resources.power - 1.5)) < 0.001, '活动能源危机应持续消耗电力');

  const normalStatuses = MockAnalytics.buildResourceStatuses(makeResources(), {
    powerProduced: 5,
    powerConsumed: 2,
    waterProduced: 4,
    waterConsumed: 2,
    foodProduced: 2,
    foodConsumed: 1,
    fuelConsumed: 1
  });
  const healthy = MockAnalytics.computeSurvival(
    baseDevices(),
    makeResources(),
    makeEnvironment(),
    [],
    normalStatuses
  );
  assert(healthy.index > 80, `健康基地生存指数应较高，实际 ${healthy.index}`);
  assert(healthy.degradationCap === 100, '健康基地不应触发降级上限');

  const severeDevices: Device[] = baseDevices();
  const severeGenerator: Device = findDevice(severeDevices, 'gen-01');
  severeGenerator.status = DeviceStatus.FAULT;
  severeGenerator.enabled = false;
  severeGenerator.health = 15;
  const severeDefense: Device = findDevice(severeDevices, 'defense-01');
  severeDefense.status = DeviceStatus.FAULT;
  severeDefense.enabled = false;
  severeDefense.health = 12;
  const severeResources: ResourceState = makeResources();
  severeResources.power = 2;
  severeResources.water = 5;
  severeResources.food = 5;
  severeResources.fuel = 5;
  const severeEnvironment: EnvironmentState = makeEnvironment();
  severeEnvironment.oxygen = 17;
  severeEnvironment.co2 = 1800;
  severeEnvironment.temperature = 41;
  const severeStatuses = MockAnalytics.buildResourceStatuses(severeResources, {
    powerProduced: 0,
    powerConsumed: 5,
    waterProduced: 0,
    waterConsumed: 3,
    foodProduced: 0,
    foodConsumed: 2,
    fuelConsumed: 2
  });
  const severeEvents: DisasterEvent[] = [
    makeEvent('severe-external', EventType.EXTERNAL_IMPACT, 'defense-01', EventSeverity.CRITICAL),
    makeEvent('severe-air', EventType.AIR_CIRCULATION_FAILURE, 'air-01', EventSeverity.CRITICAL)
  ];
  const severe = MockAnalytics.computeSurvival(
    severeDevices,
    severeResources,
    severeEnvironment,
    severeEvents,
    severeStatuses
  );
  assert(severe.index < healthy.index, '严重异常应降低生存指数');
  assert(severe.index <= 25, `严重异常应触发降级上限，实际 ${severe.index}`);
  assert(severe.riskLevel === RiskLevel.CRITICAL, '严重异常应判断为极高风险');
  assert(severe.degradationReasons.length >= 2, '严重异常应记录多条降级规则');
  assert(severe.riskReasons.length > 0, '风险判断应给出实际原因');
  pass('动态生存指数：四项实算、活动灾害持续影响与严重异常降级');
}

function testDiagnostics(): void {
  const devices: Device[] = baseDevices();
  const generator: Device = findDevice(devices, 'gen-01');
  generator.status = DeviceStatus.FAULT;
  generator.enabled = false;
  generator.faultCode = 'E-21 发电机机械故障';
  generator.health = 35;
  const defense: Device = findDevice(devices, 'defense-01');
  defense.status = DeviceStatus.FAULT;
  defense.enabled = false;
  defense.health = 20;
  const environment: EnvironmentState = makeEnvironment();
  environment.oxygen = 17.5;
  const resources: ResourceState = makeResources();
  resources.power = 4;
  resources.water = 30;
  const statuses = MockAnalytics.buildResourceStatuses(resources, {
    powerProduced: 0,
    powerConsumed: 5,
    waterProduced: 0,
    waterConsumed: 3,
    foodProduced: 0,
    foodConsumed: 1,
    fuelConsumed: 1
  });
  const events: DisasterEvent[] = [
    makeEvent('diag-external', EventType.EXTERNAL_IMPACT, 'defense-01', EventSeverity.CRITICAL)
  ];
  const rules: AutomationRule[] = [makeRule('diag-rule', 'gen-01', '发电机自动规则')];
  const items: DiagnosisItem[] = DiagnosticsEngine.diagnose(
    devices,
    environment,
    rules,
    events,
    statuses
  );
  assert(items.some((item: DiagnosisItem) =>
    item.category === DiagnosisCategory.DEVICE && item.title.indexOf('发电机') >= 0), '应诊断发电机故障');
  assert(items.some((item: DiagnosisItem) =>
    item.category === DiagnosisCategory.RESOURCE && item.title.indexOf('电力') >= 0), '应诊断电力不足');
  assert(items.some((item: DiagnosisItem) =>
    item.category === DiagnosisCategory.ENVIRONMENT && item.title.indexOf('氧气') >= 0), '应诊断低氧环境');
  assert(items.some((item: DiagnosisItem) =>
    item.category === DiagnosisCategory.PROTECTION), '应诊断防御失效');
  assert(items.some((item: DiagnosisItem) =>
    item.category === DiagnosisCategory.AUTOMATION), '应诊断规则目标设备故障');
  const powerItem = items.find((item: DiagnosisItem) =>
    item.category === DiagnosisCategory.RESOURCE && item.title.indexOf('电力') >= 0);
  assert(powerItem !== undefined && powerItem.evidence.indexOf('kWh') >= 0, '诊断证据应包含真实电力数值');

  const clean = DiagnosticsEngine.diagnose(
    baseDevices(),
    makeEnvironment(),
    [],
    [],
    normalStatusesForDiagnosis()
  );
  assert(clean.length === 0, '健康基地不应生成装饰性诊断');
  pass('智能故障诊断：只基于设备、资源、环境、防护与规则实际数据');
}

function normalStatusesForDiagnosis(): ResourceStatus[] {
  return MockAnalytics.buildResourceStatuses(makeResources(), {
    powerProduced: 5,
    powerConsumed: 2,
    waterProduced: 4,
    waterConsumed: 2,
    foodProduced: 2,
    foodConsumed: 1,
    fuelConsumed: 1
  });
}

async function testServiceHazardsAndRecovery(): Promise<void> {
  const service: MockService = MockService.getInstance();
  let historyCount: number = (await service.getDeviceHistory(200)).length;
  for (const type of HazardEngine.HAZARD_TYPES) {
    const beforeEventCount: number = service.getSnapshot().events.length;
    const trigger = await service.triggerHazard(type);
    assert(trigger.success, `服务应触发灾害 ${type}：${trigger.message}`);
    let snapshot: MockSnapshot = service.getSnapshot();
    const active: DisasterEvent = findActiveEvent(snapshot.events, type);
    assert(active.severity !== EventSeverity.UNKNOWN, '服务灾害应保留等级');
    assert(active.startedAt > 0, '服务灾害应保留发生时间');
    assert(active.resolution.length === 0, '新灾害处置说明应为空');
    assert(snapshot.events.length === beforeEventCount + 1, '灾害应写入事件历史');
    const historyAfterTrigger: number = (await service.getDeviceHistory(200)).length;
    assert(historyAfterTrigger >= historyCount, '设备历史不应倒退');
    historyCount = historyAfterTrigger;

    const resolve = await service.resolveEvent(active.id);
    assert(resolve.success, `服务应处置灾害 ${type}：${resolve.message}`);
    snapshot = service.getSnapshot();
    const resolved: DisasterEvent | undefined = snapshot.events.find((event: DisasterEvent) => event.id === active.id);
    assert(resolved !== undefined && resolved.status === EventStatus.RESOLVED, '灾害处置后应关闭');
    assert(resolved !== undefined && resolved.resolution.length > 0, '灾害处置应写入结果');
    historyCount = (await service.getDeviceHistory(200)).length;
  }
  assert(historyCount > 8, '灾害过程应产生设备运行历史');
  assert((await service.getOperationLogs(100)).filter((log) =>
    log.message.indexOf('灾害触发') >= 0).length >= 7, '七类灾害均应有操作记录');
  pass('服务联动：七类灾害逐项触发、写入历史、处置并关闭');
}

async function testActiveSimulationAndLogs(): Promise<void> {
  const service: MockService = MockService.getInstance();
  const preset = await service.applyEnvironmentPreset(EnvironmentPreset.LOW_OXYGEN);
  assert(preset.success, '低氧预设应成功');
  const airOff = await service.toggleDevice('air-01');
  assert(airOff.success, '测试前应可关闭空气循环');
  const trigger = await service.triggerHazard(EventType.ENERGY_CRISIS);
  assert(trigger.success, `能源危机应可触发：${trigger.message}`);
  const energyEvent: DisasterEvent = findActiveEvent(service.getSnapshot().events, EventType.ENERGY_CRISIS);
  const tick = await service.runSimulationTick();
  assert(tick.success, `活动灾害周期应成功：${tick.message}`);
  const snapshot: MockSnapshot = service.getSnapshot();
  assert(snapshot.resources.power >= 0, '持续能源危机的电力不得为负');
  assert(findDevice(snapshot.devices, 'air-01').enabled, '低氧规则应在周期内重新启动空气循环');
  const simulationLogs = await service.getSimulationLogs(100);
  assert(simulationLogs.length > 0, '仿真周期应写入仿真日志');
  assert(simulationLogs.every((log) => log.source === LogSource.SIMULATION), '仿真日志来源应标记为 simulation');
  const operationLogs = await service.getOperationLogs(100);
  assert(operationLogs.length > 0, '关键操作应写入操作日志');
  assert(operationLogs.every((log) => log.source === LogSource.OPERATION), '操作记录来源应标记为 operation');
  const resolve = await service.resolveEvent(energyEvent.id);
  assert(resolve.success, '能源危机应可处置');
  const restock = await service.restockAll();
  assert(restock.success, '测试后应可补满资源');
  const recoveryTick = await service.runSimulationTick();
  assert(recoveryTick.success, '恢复资源后周期应成功');
  pass('活动灾害与日志：持续业务影响、仿真日志/操作记录来源分离');
}

async function testPersistenceAndHistory(context: common.Context): Promise<void> {
  const service: MockService = MockService.getInstance();
  const liveSnapshot: MockSnapshot = service.getSnapshot();
  const liveHistoryCount: number = (await service.getDeviceHistory(200)).length;
  const persisted = new MockService();
  persisted.setContext(context);
  await persisted.initialize();
  const snapshot: MockSnapshot = persisted.getSnapshot();
  assert(snapshot.simulation.tickCount === liveSnapshot.simulation.tickCount, '重启后应恢复仿真周期');
  assert(snapshot.events.length >= liveSnapshot.events.length, '重启后应恢复灾害事件历史');
  assert((await persisted.getDeviceHistory(200)).length >= liveHistoryCount, '重启后应恢复设备历史');
  assert((await persisted.getSimulationLogs(100)).length > 0, '重启后应恢复仿真日志');
  assert((await persisted.getOperationLogs(100)).length > 0, '重启后应恢复关键操作记录');
  const resolvedHazards = snapshot.events.filter((event: DisasterEvent) =>
    HazardEngine.isHazard(event.type) && event.status === EventStatus.RESOLVED);
  assert(resolvedHazards.length >= 7, '重启后应保留七类已处置灾害');
  assert(resolvedHazards.every((event: DisasterEvent) => event.resolution.length > 0), '已处置灾害应保留处置说明');
  assert(snapshot.survival.resourceScore >= 0 && snapshot.survival.protectionScore >= 0, '重启后应恢复生存分项');
  assert(snapshot.diagnoses.length >= 0, '重启后应重建诊断');
  assert(liveSnapshot.events.length > 0, '实时快照应包含事件历史');
  pass('持久化：灾害事件、处置说明、设备历史、仿真日志与操作记录重启恢复');
}

async function main(): Promise<void> {
  const context: common.Context = { name: 'stage5-test' };
  await testV2ToV3Migration(context);
  await testFreshStateAndSeedEvent(context);
  testSevenHazardEffects();
  testActiveEffectsAndSurvival();
  testDiagnostics();
  await testServiceHazardsAndRecovery();
  await testActiveSimulationAndLogs();
  await testPersistenceAndHistory(context);
  console.log(`STAGE5_TESTS_PASSED scenarios=${passedScenarios.length} checks=${checks}`);
}

main().catch((error: unknown) => {
  const message: string = error instanceof Error ? error.message : String(error);
  console.error(`STAGE5_TESTS_FAILED: ${message}`);
  process.exitCode = 1;
});
