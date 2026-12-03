import { common } from '@kit.AbilityKit';
import { __test } from '@kit.ArkData';
import { AppLimits } from './common/constants/AppConstants';
import { AppDatabase } from './database/AppDatabase';
import { DatabaseSchema } from './database/DatabaseSchema';
import { AutomationRule } from './models/AutomationRule';
import { BaseConfig } from './models/BaseConfig';
import { Device } from './models/Device';
import { DisasterEvent } from './models/DisasterEvent';
import {
  ComparisonOperator,
  DeviceStatus,
  DeviceType,
  EnvironmentPreset,
  EventSeverity,
  EventStatus,
  EventType,
  MetricKey,
  RuleAction,
  RunMode
} from './models/Enums';
import { EnvironmentState } from './models/EnvironmentState';
import { AddRuleInput, ActionResult, MockSnapshot } from './models/MockSnapshot';
import { ResourceFlow } from './models/ResourceFlow';
import { ResourceState } from './models/ResourceState';
import { SimulationTickInput, SimulationTickResult } from './models/SimulationStep';
import { MockAnalytics } from './services/MockAnalytics';
import { MockService } from './services/MockService';
import { SimulationEngine } from './services/SimulationEngine';
import { SimulationService } from './services/SimulationService';

declare const console: {
  log(message: string): void;
  error(message: string): void;
};

declare const process: {
  exitCode: number;
};

declare function setTimeout(callback: () => void, milliseconds: number): number;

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
  powerDrawWatts: number,
  powerOutputWatts: number,
  health: number,
  status: DeviceStatus
): Device {
  return {
    id: id,
    name: name,
    type: type,
    enabled: enabled,
    powerDrawWatts: powerDrawWatts,
    powerOutputWatts: powerOutputWatts,
    health: health,
    status: status,
    faultCode: '',
    runtimeSeconds: 0,
    lastUpdatedAt: 1000
  };
}

function makeRule(
  id: string,
  name: string,
  metric: MetricKey,
  compareOperator: ComparisonOperator,
  threshold: number,
  targetDeviceId: string,
  ruleAction: RuleAction,
  priority: number,
  cooldownSeconds: number,
  createdAt: number
): AutomationRule {
  return {
    id: id,
    name: name,
    metric: metric,
    compareOperator: compareOperator,
    threshold: threshold,
    targetDeviceId: targetDeviceId,
    ruleAction: ruleAction,
    priority: priority,
    cooldownSeconds: cooldownSeconds,
    enabled: true,
    lastTriggeredAt: 0,
    triggerCount: 0,
    createdAt: createdAt
  };
}

function makeConfig(
  runMode: RunMode = RunMode.NORMAL,
  automationEnabled: boolean = true
): BaseConfig {
  return {
    baseName: '测试方舟',
    runMode: runMode,
    simulationSpeed: 1,
    automationEnabled: automationEnabled,
    notificationsEnabled: true
  };
}

function makeEnvironment(
  temperature: number = 22,
  humidity: number = 50,
  oxygen: number = 20.9,
  co2: number = 500,
  soilMoisture: number = 60
): EnvironmentState {
  return {
    temperature: temperature,
    humidity: humidity,
    oxygen: oxygen,
    co2: co2,
    soilMoisture: soilMoisture,
    updatedAt: 1000
  };
}

function makeResources(
  power: number = 80,
  water: number = 300,
  food: number = 200,
  fuel: number = 100
): ResourceState {
  return {
    power: power,
    powerCapacity: AppLimits.POWER_MAX,
    water: water,
    waterCapacity: AppLimits.WATER_MAX,
    food: food,
    foodCapacity: AppLimits.FOOD_MAX,
    fuel: fuel,
    fuelCapacity: AppLimits.FUEL_MAX,
    updatedAt: 1000
  };
}

function simulate(
  devices: Device[],
  environment: EnvironmentState,
  resources: ResourceState,
  rules: AutomationRule[],
  events: DisasterEvent[],
  config: BaseConfig,
  now: number = 100000,
  simulatedHours: number = 1
): SimulationTickResult {
  const input: SimulationTickInput = {
    devices: devices,
    environment: environment,
    resources: resources,
    rules: rules,
    events: events,
    config: config,
    tickIndex: 1,
    now: now,
    simulatedHours: simulatedHours
  };
  return SimulationEngine.step(input);
}

function requireDevice(devices: Device[], id: string): Device {
  const device: Device | undefined = devices.find((item: Device) => item.id === id);
  if (device === undefined) {
    throw new Error(`测试设备不存在：${id}`);
  }
  return device;
}

function requireRule(rules: AutomationRule[], id: string): AutomationRule {
  const rule: AutomationRule | undefined = rules.find((item: AutomationRule) => item.id === id);
  if (rule === undefined) {
    throw new Error(`测试规则不存在：${id}`);
  }
  return rule;
}

function eventOfType(events: DisasterEvent[], type: EventType): DisasterEvent | null {
  for (const event of events) {
    if (event.type === type) {
      return event;
    }
  }
  return null;
}

async function testLegacyMigration(context: common.Context): Promise<void> {
  __test.reset();
  for (const sql of DatabaseSchema.CREATE_STATEMENTS) {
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
  await __test.insertRaw('ark_meta', {
    key: 'seed_completed',
    value: '1'
  });
  __test.setVersion(1);

  const migrated = new MockService();
  migrated.setContext(context);
  await migrated.initialize();
  const snapshot: MockSnapshot = migrated.getSnapshot();
  assert(snapshot.devices.length === 1, 'v1 数据迁移后应保留已有设备');
  assert(snapshot.devices[0].id === 'legacy-01', '迁移后设备 ID 应保持不变');
  assert(__test.getTableRowCount('energy_records') === 0, 'v2 迁移应创建能耗表且不伪造记录');
  assert(snapshot.simulation.tickCount === 0, '迁移后仿真周期应从 0 开始');
  pass('数据库迁移：v1 升级到 v2 保留设备并新增能耗表');

  await AppDatabase.getInstance().close();
  __test.reset();
}

async function testFreshLaunchAndFirstTick(context: common.Context): Promise<void> {
  const service: MockService = MockService.getInstance();
  service.setContext(context);
  await service.initialize();
  let snapshot: MockSnapshot = service.getSnapshot();
  assert(snapshot.devices.length === 8, '首次启动应有 8 台设备');
  assert(snapshot.rules.length === 4, '首次启动应有 4 条规则');
  assert(snapshot.events.length === 2, '首次启动应有 2 起事件');
  assert(snapshot.simulation.tickCount === 0, '首次启动仿真周期应为 0');
  assert(snapshot.latestEnergy === null, '首次启动尚无能耗记录');
  assert(__test.getTableRowCount('energy_records') === 0, '首次启动能耗表应为空');
  assert(snapshot.resourceStatuses.length === 4, '资源状态应有四项');
  assert(snapshot.resourceStatuses[0].sustainHours === -1, '无流量时资源应显示供需平衡');

  const beforeGenerator: Device = requireDevice(snapshot.devices, 'gen-01');
  const tickResult: ActionResult = await service.runSimulationTick();
  assert(tickResult.success, `首个仿真周期应成功：${tickResult.message}`);
  snapshot = service.getSnapshot();
  assert(snapshot.simulation.tickCount === 1, '首个周期后周期数应为 1');
  assert(snapshot.simulation.simulatedHours === 1, '速度 1 时首个周期应推进 1 小时');
  assert(snapshot.latestEnergy !== null, '首个周期后应产生能耗记录');
  assert(__test.getTableRowCount('energy_records') === 1, '能耗记录应写入数据库');
  assert((await service.getEnergyHistory(10)).length === 1, '应能查询到能耗历史');
  const afterGenerator: Device = requireDevice(snapshot.devices, 'gen-01');
  assert(afterGenerator.runtimeSeconds > beforeGenerator.runtimeSeconds, '运行设备运行时长应增加');
  assert(afterGenerator.health < beforeGenerator.health, '运行设备健康度应发生磨损');
  assert(snapshot.latestEnergy !== null && snapshot.latestEnergy.producedKwh > 0, '发电机应产生电能');
  assert(snapshot.latestEnergy !== null && snapshot.latestEnergy.consumedKwh > 0, '设备应消耗电能');
  const powerStatus = snapshot.resourceStatuses[0];
  const fuelStatus = snapshot.resourceStatuses[3];
  assert(powerStatus.netRate > 0, '正常模式下电力应呈净盈余');
  assert(fuelStatus.netRate < 0, '发电机运行应消耗燃料');
  assert((await service.getEnvironmentHistory(10)).length === 2, '仿真周期应追加环境历史');
  assert((await service.getResourceHistory(10)).length === 2, '仿真周期应追加资源历史');
  pass('首次启动与首周期：能耗、历史、健康与运行时长落盘');

  const restarted = new MockService();
  restarted.setContext(context);
  await restarted.initialize();
  const restored: MockSnapshot = restarted.getSnapshot();
  assert(restored.simulation.tickCount === 1, '重启后应恢复仿真周期数');
  assert(restored.simulation.simulatedHours === 1, '重启后应恢复累计仿真时间');
  assert(restored.latestEnergy !== null && restored.latestEnergy.id > 0, '重启后应恢复最近能耗记录');
  assert((await restarted.getEnergyHistory(10)).length === 1, '重启后能耗历史应可读取');
  pass('重启恢复：仿真周期、累计时间与能耗记录');
}

function testRunModes(): void {
  const devices: Device[] = [
    makeDevice('gen', '发电机', DeviceType.GENERATOR, true, 100, 2000, 90, DeviceStatus.RUNNING),
    makeDevice('air', '空气循环', DeviceType.AIR_CIRCULATOR, true, 300, 0, 90, DeviceStatus.RUNNING),
    makeDevice('light', '照明', DeviceType.LIGHTING, true, 200, 0, 90, DeviceStatus.RUNNING)
  ];
  const environment: EnvironmentState = makeEnvironment();
  const resources: ResourceState = makeResources(100, 500, 300, 200);
  const eco: SimulationTickResult = simulate(
    devices, environment, resources, [], [], makeConfig(RunMode.ECO), 100000, 1
  );
  const normal: SimulationTickResult = simulate(
    devices, environment, resources, [], [], makeConfig(RunMode.NORMAL), 100000, 1
  );
  const emergency: SimulationTickResult = simulate(
    devices, environment, resources, [], [], makeConfig(RunMode.EMERGENCY), 100000, 1
  );
  assert(eco.energy.consumedKwh < normal.energy.consumedKwh, '节能模式应降低耗电量');
  assert(emergency.energy.consumedKwh > normal.energy.consumedKwh, '紧急模式应提高耗电量');
  assert(eco.resources.fuel > emergency.resources.fuel, '节能模式应降低燃料消耗');
  pass('运行模式：节能降低消耗，紧急提高消耗');
}

function testDeviceEnvironmentEffects(): void {
  const environment: EnvironmentState = makeEnvironment(22, 50, 20.9, 500, 60);
  const resources: ResourceState = makeResources(100, 500, 300, 200);
  const heaterOn: Device = makeDevice(
    'heat', '供暖装置', DeviceType.HEATER, true, 900, 0, 80, DeviceStatus.RUNNING
  );
  const heaterOff: Device = makeDevice(
    'heat', '供暖装置', DeviceType.HEATER, false, 900, 0, 80, DeviceStatus.IDLE
  );
  const onResult: SimulationTickResult = simulate([heaterOn], environment, resources, [], [], makeConfig());
  const offResult: SimulationTickResult = simulate([heaterOff], environment, resources, [], [], makeConfig());
  assert(onResult.environment.temperature > offResult.environment.temperature, '运行的供暖设备应提高温度');
  assert(onResult.energy.consumedKwh > offResult.energy.consumedKwh, '运行的供暖设备应消耗更多电力');
  assert(onResult.devices[0].health < offResult.devices[0].health, '运行设备应比待机设备磨损更快');
  assert(onResult.devices[0].runtimeSeconds > 0, '运行设备应累计运行时长');
  assert(offResult.devices[0].runtimeSeconds === 0, '待机设备不应累计运行时长');

  const airOn: Device = makeDevice('air', '空气循环', DeviceType.AIR_CIRCULATOR, true, 350, 0, 90, DeviceStatus.RUNNING);
  const airOff: Device = makeDevice('air', '空气循环', DeviceType.AIR_CIRCULATOR, false, 350, 0, 90, DeviceStatus.IDLE);
  const airOnResult: SimulationTickResult = simulate([airOn], environment, resources, [], [], makeConfig());
  const airOffResult: SimulationTickResult = simulate([airOff], environment, resources, [], [], makeConfig());
  assert(airOnResult.environment.co2 < airOffResult.environment.co2, '空气循环运行应降低二氧化碳');
  assert(onResult.environment.temperature !== environment.temperature, '环境应随时间动态变化');
  pass('设备与环境：供暖升温、空气循环降碳、健康与能耗联动');
}

function testResourceClampAndSustain(): void {
  const light: Device = makeDevice(
    'light', '高负载照明', DeviceType.LIGHTING, true, 1000, 0, 90, DeviceStatus.RUNNING
  );
  const low: ResourceState = makeResources(6, 0.1, 0.1, 0.1);
  const result: SimulationTickResult = simulate([light], makeEnvironment(), low, [], [], makeConfig(), 100000, 10);
  assert(result.resources.power >= 0, '电力资源不得为负数');
  assert(result.resources.water >= 0, '水资源不得为负数');
  assert(result.resources.food >= 0, '食物资源不得为负数');
  assert(result.resources.fuel >= 0, '燃料资源不得为负数');
  assert(result.resources.power === 0, '电力耗尽后应归零');
  assert(result.resources.water === 0, '水源耗尽后应归零');
  assert(result.energy.consumedKwh > 0, '资源消耗应记录到能耗');

  const flow: ResourceFlow = {
    powerProduced: 0,
    powerConsumed: 5,
    waterProduced: 0,
    waterConsumed: 2,
    foodProduced: 1,
    foodConsumed: 1,
    fuelConsumed: 1
  };
  const statuses = MockAnalytics.buildResourceStatuses(makeResources(10, 10, 10, 10), flow);
  assert(statuses[0].sustainHours === 2, `电力应预计维持 2 小时，实际 ${statuses[0].sustainHours}`);
  assert(statuses[1].sustainHours === 5, '水源应预计维持 5 小时');
  assert(statuses[2].sustainHours === -1, '食物供需平衡时应标记为无限维持');
  assert(statuses[3].sustainHours === 10, '燃料应预计维持 10 小时');
  pass('资源计算：非负钳制、生产消耗与预计维持时间');
}

function testEvents(): void {
  const lowEnv: EnvironmentState = makeEnvironment(22, 50, 17.5, 500, 60);
  const normalEnv: EnvironmentState = makeEnvironment(22, 50, 20.9, 500, 60);
  const resources: ResourceState = makeResources(80, 300, 200, 100);
  const lowResult: SimulationTickResult = simulate([], lowEnv, resources, [], [], makeConfig());
  const envEvent: DisasterEvent | null = eventOfType(lowResult.newEvents, EventType.ENVIRONMENT_ANOMALY);
  assert(envEvent !== null, '低氧环境应创建环境异常事件');
  assert(envEvent !== null && envEvent.severity === EventSeverity.CRITICAL, '低氧异常应标记为严重');
  const recovered: SimulationTickResult = simulate(
    [], normalEnv, lowResult.resources, [], lowResult.events, makeConfig()
  );
  const recoveredEvent: DisasterEvent | null = eventOfType(recovered.updatedEvents, EventType.ENVIRONMENT_ANOMALY);
  assert(recoveredEvent !== null && recoveredEvent.status === EventStatus.RESOLVED,
    '环境恢复后异常事件应自动关闭');

  const faultDevice: Device = makeDevice(
    'fault', '故障设备', DeviceType.HEATER, true, 900, 0, 8.1, DeviceStatus.RUNNING
  );
  const faultResult: SimulationTickResult = simulate(
    [faultDevice], makeEnvironment(), resources, [], [], makeConfig()
  );
  assert(faultResult.devices[0].status === DeviceStatus.FAULT, '健康度耗尽应进入故障状态');
  assert(!faultResult.devices[0].enabled, '故障设备应停止运行');
  const faultEvent: DisasterEvent | null = eventOfType(faultResult.newEvents, EventType.DEVICE_FAULT);
  assert(faultEvent !== null, '设备故障应创建故障事件');
  const duplicateFault: SimulationTickResult = simulate(
    faultResult.devices, faultResult.environment, faultResult.resources, [], faultResult.events, makeConfig(), 101000
  );
  assert(eventOfType(duplicateFault.newEvents, EventType.DEVICE_FAULT) === null, '同一设备故障不应重复创建事件');
  const repairedDevice: Device = makeDevice(
    'fault', '故障设备', DeviceType.HEATER, false, 900, 0, 40, DeviceStatus.IDLE
  );
  const repaired: SimulationTickResult = simulate(
    [repairedDevice], faultResult.environment, faultResult.resources, [], faultResult.events, makeConfig(), 102000
  );
  const resolvedFault: DisasterEvent | null = eventOfType(repaired.updatedEvents, EventType.DEVICE_FAULT);
  assert(resolvedFault !== null && resolvedFault.status === EventStatus.RESOLVED,
    '设备修复后故障事件应自动关闭');

  const lowResource: ResourceState = makeResources(5, 300, 200, 100);
  const resourceResult: SimulationTickResult = simulate([], makeEnvironment(), lowResource, [], [], makeConfig());
  const resourceEvent: DisasterEvent | null = eventOfType(resourceResult.newEvents, EventType.RESOURCE_SHORTAGE);
  assert(resourceEvent !== null, '低资源应创建资源短缺事件');
  const resourceRecovered: SimulationTickResult = simulate(
    [], makeEnvironment(), makeResources(80, 300, 200, 100), [], resourceResult.events, makeConfig(), 101000
  );
  const resolvedResource: DisasterEvent | null =
    eventOfType(resourceRecovered.updatedEvents, EventType.RESOURCE_SHORTAGE);
  assert(resolvedResource !== null && resolvedResource.status === EventStatus.RESOLVED,
    '资源恢复后短缺事件应自动关闭');
  pass('异常事件：环境、设备故障与资源短缺自动创建并恢复关闭');
}

function testRules(): void {
  const air: Device = makeDevice(
    'air', '空气循环', DeviceType.AIR_CIRCULATOR, false, 350, 0, 90, DeviceStatus.IDLE
  );
  const light: Device = makeDevice(
    'light', '照明', DeviceType.LIGHTING, true, 180, 0, 90, DeviceStatus.RUNNING
  );
  const hydro: Device = makeDevice(
    'hydro', '水培', DeviceType.HYDROPONICS, true, 420, 0, 90, DeviceStatus.RUNNING
  );
  const devices: Device[] = [air, light, hydro];
  const environment: EnvironmentState = makeEnvironment(22, 50, 18, 500, 60);
  const resources: ResourceState = makeResources(80, 300, 200, 100);
  const ruleA: AutomationRule = makeRule(
    'rule-a', '优先启动空气循环', MetricKey.OXYGEN, ComparisonOperator.LT, 19.5,
    'air', RuleAction.TURN_ON, 1, 10, 1000
  );
  const ruleB: AutomationRule = makeRule(
    'rule-b', '次级启动空气循环', MetricKey.OXYGEN, ComparisonOperator.LT, 19.5,
    'air', RuleAction.TURN_ON, 2, 10, 1001
  );
  const result: SimulationTickResult = simulate(
    devices, environment, resources, [ruleB, ruleA], [], makeConfig(), 100000
  );
  assert(result.firedRuleIds.length === 1, '同一设备只应由最高优先级规则触发一次');
  assert(result.firedRuleIds[0] === 'rule-a', '优先级数字更小的规则应先执行');
  const firedA: AutomationRule = requireRule(result.rules, 'rule-a');
  const skippedB: AutomationRule = requireRule(result.rules, 'rule-b');
  assert(firedA.triggerCount === 1 && firedA.lastTriggeredAt === 100000, '触发规则应更新触发次数与时间');
  assert(skippedB.triggerCount === 0, '目标已满足时次级规则不应重复触发');
  assert(requireDevice(result.devices, 'air').enabled, '规则应将目标设备启动');

  const airOff: Device = makeDevice(
    'air', '空气循环', DeviceType.AIR_CIRCULATOR, false, 350, 0, 90, DeviceStatus.IDLE
  );
  const cooldownResult: SimulationTickResult = simulate(
    [airOff, light, hydro], environment, resources, [firedA], [], makeConfig(), 101000
  );
  assert(cooldownResult.firedRuleIds.length === 0, '冷却时间内规则不应再次触发');
  const afterCooldown: SimulationTickResult = simulate(
    [airOff, light, hydro], environment, resources, [firedA], [], makeConfig(), 111000
  );
  assert(afterCooldown.firedRuleIds.indexOf('rule-a') >= 0, '冷却结束后规则应可再次触发');

  const antiDuplicate: SimulationTickResult = simulate(
    result.devices, environment, resources, [firedA], [], makeConfig(), 111000
  );
  assert(antiDuplicate.firedRuleIds.length === 0, '目标已运行时规则不应重复触发');

  const faultDevice: Device = makeDevice(
    'air', '空气循环', DeviceType.AIR_CIRCULATOR, false, 350, 0, 10, DeviceStatus.FAULT
  );
  const faultResult: SimulationTickResult = simulate(
    [faultDevice, light, hydro], environment, resources, [ruleA], [], makeConfig(), 200000
  );
  assert(faultResult.firedRuleIds.length === 0, '目标设备故障时规则不应触发');

  const noPower: ResourceState = makeResources(0.1, 300, 200, 100);
  const noPowerResult: SimulationTickResult = simulate(
    [airOff, light, hydro], environment, noPower, [ruleA], [], makeConfig(), 200000
  );
  assert(noPowerResult.firedRuleIds.length === 0, '电力不足时启动规则不应触发');

  const disabledResult: SimulationTickResult = simulate(
    [airOff, light, hydro], environment, resources, [ruleA], [], makeConfig(RunMode.NORMAL, false), 200000
  );
  assert(disabledResult.firedRuleIds.length === 0, '自动化关闭时规则不应执行');

  const lteRule: AutomationRule = makeRule(
    'rule-lte', '水源低于阈值关闭照明', MetricKey.WATER, ComparisonOperator.LTE, 500,
    'light', RuleAction.TURN_OFF, 1, 10, 1002
  );
  const gtRule: AutomationRule = makeRule(
    'rule-gt', '水源充足关闭水培', MetricKey.WATER, ComparisonOperator.GT, 100,
    'hydro', RuleAction.TURN_OFF, 2, 10, 1003
  );
  const operatorsResult: SimulationTickResult = simulate(
    [airOff, light, hydro], environment, resources, [lteRule, gtRule], [], makeConfig(), 200000
  );
  assert(operatorsResult.firedRuleIds.indexOf('rule-lte') >= 0, 'LTE 比较运算符应正确触发');
  assert(operatorsResult.firedRuleIds.indexOf('rule-gt') >= 0, 'GT 比较运算符应正确触发');
  assert(!requireDevice(operatorsResult.devices, 'light').enabled, '关闭动作应更新目标设备');
  assert(!requireDevice(operatorsResult.devices, 'hydro').enabled, '第二台目标设备也应关闭');
  pass('规则引擎：优先级、冷却、防重复、故障/缺电跳过与比较运算符');
}

async function testRuleAndSimulationIntegration(context: common.Context): Promise<void> {
  const service: MockService = MockService.getInstance();
  snapshotCheck(service.getSnapshot());
  const presetResult = await service.applyEnvironmentPreset(EnvironmentPreset.LOW_OXYGEN);
  assert(presetResult.success, `低氧预设应成功：${presetResult.message}`);
  const disableSeedRule = await service.setRuleEnabled('rule-oxygen-low', false);
  assert(disableSeedRule.success, '测试前应能停用默认低氧规则');
  const airOff = await service.toggleDevice('air-01');
  assert(airOff.success, `关闭空气循环应成功：${airOff.message}`);
  const input: AddRuleInput = {
    name: '低氧自动通风',
    metric: MetricKey.OXYGEN,
    compareOperator: ComparisonOperator.LT,
    threshold: 18.5,
    targetDeviceId: 'air-01',
    ruleAction: RuleAction.TURN_ON,
    cooldownSeconds: 60
  };
  const addResult = await service.addRule(input);
  assert(addResult.success, `创建联动规则应成功：${addResult.message}`);
  const tickResult = await service.runSimulationTick();
  assert(tickResult.success, `联动仿真周期应成功：${tickResult.message}`);
  let snapshot: MockSnapshot = service.getSnapshot();
  assert(requireDevice(snapshot.devices, 'air-01').enabled, '低氧规则应自动启动空气循环');
  const rule = snapshot.rules.find((item: AutomationRule) => item.name === '低氧自动通风');
  assert(rule !== undefined && rule.triggerCount === 1, '联动规则应记录一次触发');
  assert(
    snapshot.events.some((event: DisasterEvent) =>
      event.type === EventType.ENVIRONMENT_ANOMALY && event.status === EventStatus.ACTIVE),
    '低氧环境应生成活动环境事件'
  );
  assert(__test.getTableRowCount('energy_records') === 2, '第二个周期应新增能耗记录');

  await service.runSimulationTick();
  snapshot = service.getSnapshot();
  const ruleAfterCooldown = snapshot.rules.find((item: AutomationRule) => item.name === '低氧自动通风');
  assert(ruleAfterCooldown !== undefined && ruleAfterCooldown.triggerCount === 1,
    '连续周期内规则冷却与防重复应生效');

  const normalResult = await service.applyEnvironmentPreset(EnvironmentPreset.NORMAL);
  assert(normalResult.success, '恢复标准环境应成功');
  await service.runSimulationTick();
  snapshot = service.getSnapshot();
  assert(
    !snapshot.events.some((event: DisasterEvent) =>
      event.type === EventType.ENVIRONMENT_ANOMALY && event.status === EventStatus.ACTIVE),
    '环境恢复后系统环境事件应自动关闭'
  );

  const repairResult = await service.repairDevice('heat-01');
  assert(repairResult.success, `故障检修应成功：${repairResult.message}`);
  const heat = requireDevice(snapshot.devices, 'heat-01');
  assert(heat.status === DeviceStatus.IDLE && heat.faultCode.length === 0, '检修后设备应离开故障状态');
  await service.runSimulationTick();
  snapshot = service.getSnapshot();
  assert(
    !snapshot.events.some((event: DisasterEvent) =>
      event.type === EventType.DEVICE_FAULT &&
        event.affectedDeviceId === 'heat-01' &&
        event.status === EventStatus.ACTIVE),
    '设备修复后故障事件应自动关闭'
  );

  const crudInput: AddRuleInput = {
    name: 'CRUD 测试规则',
    metric: MetricKey.POWER,
    compareOperator: ComparisonOperator.LT,
    threshold: 10,
    targetDeviceId: 'light-01',
    ruleAction: RuleAction.TURN_OFF,
    cooldownSeconds: 30
  };
  const crudAdd = await service.addRule(crudInput);
  assert(crudAdd.success, '新增 CRUD 规则应成功');
  const crudRule = service.getSnapshot().rules.find((item: AutomationRule) => item.name === 'CRUD 测试规则');
  assert(crudRule !== undefined, '新增规则应出现在快照中');
  if (crudRule === undefined) {
    throw new Error('CRUD 规则缺失');
  }
  const updatedInput: AddRuleInput = {
    name: 'CRUD 规则已修改',
    metric: MetricKey.POWER,
    compareOperator: ComparisonOperator.LT,
    threshold: 15,
    targetDeviceId: 'light-01',
    ruleAction: RuleAction.TURN_OFF,
    cooldownSeconds: 45
  };
  const updateResult = await service.updateRule(crudRule.id, updatedInput);
  assert(updateResult.success, '修改规则应成功');
  const updatedRule = requireRule(service.getSnapshot().rules, crudRule.id);
  assert(updatedRule.name === 'CRUD 规则已修改' && updatedRule.cooldownSeconds === 45, '规则修改应持久化到内存');
  const disableResult = await service.setRuleEnabled(crudRule.id, false);
  assert(disableResult.success, '停用规则应成功');
  assert(!requireRule(service.getSnapshot().rules, crudRule.id).enabled, '规则应变为停用状态');
  const deleteResult = await service.deleteRule(crudRule.id);
  assert(deleteResult.success, '删除规则应成功');
  assert(!service.getSnapshot().rules.some((item: AutomationRule) => item.id === crudRule.id), '规则应从快照删除');
  pass('服务联动：低氧规则触发、环境/故障事件关闭、规则增改停删');

  const persisted = new MockService();
  persisted.setContext(context);
  await persisted.initialize();
  const restored: MockSnapshot = persisted.getSnapshot();
  assert(restored.simulation.tickCount === 5, `重启后应恢复 5 个周期，实际 ${restored.simulation.tickCount}`);
  assert((await persisted.getEnergyHistory(20)).length === 5, '重启后应恢复 5 条能耗记录');
  const restoredRule = restored.rules.find((item: AutomationRule) => item.name === '低氧自动通风');
  assert(restoredRule !== undefined && restoredRule.triggerCount === 1, '重启后规则触发次数应恢复');
  pass('持久化联动：周期、能耗、规则触发与事件状态重启恢复');
}

function snapshotCheck(snapshot: MockSnapshot): void {
  assert(snapshot.simulation.tickCount >= 1, '进入联动测试前应已有仿真周期');
  assert(snapshot.devices.length === 8, '联动测试应使用完整设备集');
}

async function testSimulationServiceLifecycle(): Promise<void> {
  const simulation: SimulationService = SimulationService.getInstance();
  assert(!simulation.isRunning(), '仿真服务初始应处于暂停状态');
  simulation.start();
  assert(simulation.isRunning(), '启动后仿真服务应处于运行状态');
  simulation.start();
  assert(simulation.isRunning(), '重复启动不应创建第二个调度器');
  simulation.stop();
  assert(!simulation.isRunning(), '停止后仿真服务应处于暂停状态');
  await new Promise<void>((resolve: () => void) => {
    setTimeout(resolve, 80);
  });
  assert(!MockService.getInstance().getSnapshot().simulation.running, '停止后快照应反映暂停状态');
  pass('统一调度：启动幂等、暂停清理定时器');
}

async function main(): Promise<void> {
  const context: common.Context = { name: 'stage4-test' };
  await testLegacyMigration(context);
  await testFreshLaunchAndFirstTick(context);
  testRunModes();
  testDeviceEnvironmentEffects();
  testResourceClampAndSustain();
  testEvents();
  testRules();
  await testRuleAndSimulationIntegration(context);
  await testSimulationServiceLifecycle();
  console.log(`STAGE4_TESTS_PASSED scenarios=${passedScenarios.length} checks=${checks}`);
}

main().catch((error: unknown) => {
  const message: string = error instanceof Error ? error.message : String(error);
  console.error(`STAGE4_TESTS_FAILED: ${message}`);
  process.exitCode = 1;
});
