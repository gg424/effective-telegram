import { common } from '@kit.AbilityKit';
import { __test } from '@kit.ArkData';
import { AppLimits } from './common/constants/AppConstants';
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
  LogSource,
  MetricKey,
  RuleAction,
  RunMode
} from './models/Enums';
import { EnvironmentState } from './models/EnvironmentState';
import { AddRuleInput, ActionResult, MockListener, MockSnapshot } from './models/MockSnapshot';
import { OperationLog } from './models/OperationLog';
import { ResourceFlow } from './models/ResourceFlow';
import { ResourceState } from './models/ResourceState';
import { SimulationTickInput, SimulationTickResult } from './models/SimulationStep';
import { HazardEngine, HazardTriggerResult } from './services/HazardEngine';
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
let lastChecks: number = 0;
const passedScenarios: string[] = [];

function assert(condition: boolean, message: string): void {
  if (!condition) {
    throw new Error(message);
  }
  checks++;
}

function pass(name: string): void {
  const scenarioChecks: number = checks - lastChecks;
  lastChecks = checks;
  passedScenarios.push(name);
  console.log(`PASS ${name} [checks=${scenarioChecks}]`);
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

function makeConfig(runMode: RunMode = RunMode.NORMAL, automationEnabled: boolean = false): BaseConfig {
  return {
    baseName: '阶段六测试基地',
    runMode: runMode,
    simulationSpeed: 1,
    automationEnabled: automationEnabled,
    notificationsEnabled: true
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
  hours: number = 1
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
    simulatedHours: hours
  };
  return SimulationEngine.step(input);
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

function countActive(events: DisasterEvent[], type: EventType, affectedId: string = ''): number {
  let count: number = 0;
  for (const event of events) {
    if (
      event.type === type &&
      event.status === EventStatus.ACTIVE &&
      (affectedId.length === 0 || event.affectedDeviceId === affectedId)
    ) {
      count += 1;
    }
  }
  return count;
}

function delay(milliseconds: number): Promise<void> {
  return new Promise<void>((resolve: () => void) => {
    setTimeout(resolve, milliseconds);
  });
}

async function testA01BootstrapAndData(service: MockService, context: common.Context): Promise<void> {
  __test.reset();
  service.setContext(context);
  await service.initialize();
  const snapshot: MockSnapshot = service.getSnapshot();
  assert(snapshot.devices.length === 8, `首次启动应有 8 台设备，实际 ${snapshot.devices.length}`);
  assert(snapshot.rules.length === 4, `首次启动应有 4 条规则，实际 ${snapshot.rules.length}`);
  assert(snapshot.events.length === 2, `首次启动应有 2 起事件，实际 ${snapshot.events.length}`);
  assert(snapshot.survival.index >= 0 && snapshot.survival.index <= 100, '生存指数应在 0–100');
  assert(snapshot.survival.resourceScore > 0, '生存指数应包含资源分');
  assert(snapshot.survival.environmentScore > 0, '生存指数应包含环境分');
  assert(snapshot.survival.deviceScore > 0, '生存指数应包含设备分');
  assert(snapshot.survival.protectionScore > 0, '生存指数应包含防护分');
  assert(snapshot.diagnoses.length > 0, '预置故障设备应产生实际诊断');
  assert((await service.getDeviceHistory(100)).length === 8, '首次启动应写入 8 条设备基线历史');
  assert((await service.getSimulationLogs(20)).length === 0, '首次启动前不应伪造仿真日志');
  assert((await service.getOperationLogs(20)).length > 0, '首次启动应写入初始化操作记录');
  pass('A01 正常：首次启动统一数据、八类设备、规则、事件、生存分项与诊断');
}

function testA02DeviceSwitchAffectsConsumption(): void {
  const lightOn: Device[] = baseDevices();
  const lightOff: Device[] = baseDevices();
  const onResources: ResourceState = makeResources();
  const offResources: ResourceState = makeResources();
  onResources.power = 50;
  offResources.power = 50;
  const offLight: Device = findDevice(lightOff, 'light-01');
  offLight.enabled = false;
  offLight.status = DeviceStatus.IDLE;
  const onResult: SimulationTickResult = simulate(lightOn, makeEnvironment(), onResources, [], [], makeConfig());
  const offResult: SimulationTickResult = simulate(lightOff, makeEnvironment(), offResources, [], [], makeConfig());
  const powerDifference: number = onResult.energy.consumedKwh - offResult.energy.consumedKwh;
  assert(powerDifference > 0.1, `关闭照明应明显降低耗电，实际差 ${powerDifference}`);
  assert(onResult.resources.power < offResult.resources.power, '开启设备应消耗更多电力');
  assert(powerDifference < 0.3, `照明耗电差应在 0.18 kWh 附近，实际 ${powerDifference}`);
  pass('A02 正常：设备开关真实影响电力消耗与资源余量');
}

function testA03DeviceOperationAffectsEnvironment(): void {
  const airOn: Device[] = baseDevices();
  const airOff: Device[] = baseDevices();
  const offAir: Device = findDevice(airOff, 'air-01');
  offAir.enabled = false;
  offAir.status = DeviceStatus.IDLE;
  const onResult: SimulationTickResult = simulate(airOn, makeEnvironment(), makeResources(), [], [], makeConfig());
  const offResult: SimulationTickResult = simulate(airOff, makeEnvironment(), makeResources(), [], [], makeConfig());
  assert(
    onResult.environment.oxygen > offResult.environment.oxygen,
    '空气循环运行应比停机产生更高氧气'
  );
  assert(
    onResult.environment.co2 < offResult.environment.co2,
    '空气循环运行应比停机降低二氧化碳'
  );
  pass('A03 正常：设备运行真实影响环境氧气与二氧化碳');
}

async function testA04RuleTriggersDevice(service: MockService): Promise<void> {
  const preset = await service.applyEnvironmentPreset(EnvironmentPreset.LOW_OXYGEN);
  assert(preset.success, `低氧预设应成功：${preset.message}`);
  const airOff = await service.toggleDevice('air-01');
  assert(airOff.success, `测试前应能关闭空气循环：${airOff.message}`);
  assert(!findDevice(service.getSnapshot().devices, 'air-01').enabled, '空气循环应处于关闭状态');
  const tick = await service.runSimulationTick();
  assert(tick.success, `低氧规则周期应成功：${tick.message}`);
  const snapshot: MockSnapshot = service.getSnapshot();
  assert(findDevice(snapshot.devices, 'air-01').enabled, '低氧规则应重新启动空气循环');
  const rule: AutomationRule | undefined = snapshot.rules.find((item: AutomationRule) =>
    item.name === '氧气过低启动空气循环');
  assert(rule !== undefined && rule.triggerCount >= 1, '自动化规则应记录真实触发次数');
  pass('A04 正常：自动化规则读取环境并触发设备动作');
}

async function testA05HazardAndDuplicatePrevention(service: MockService): Promise<void> {
  await service.applyEnvironmentPreset(EnvironmentPreset.NORMAL);
  await service.runSimulationTick();
  const before: MockSnapshot = service.getSnapshot();
  const beforeActiveHazard: number = countActive(before.events, EventType.AIR_CIRCULATION_FAILURE);
  assert(beforeActiveHazard === 0, '触发前不应存在空气循环故障灾害');
  const trigger = await service.triggerHazard(EventType.AIR_CIRCULATION_FAILURE);
  assert(trigger.success, `空气循环故障应可触发：${trigger.message}`);
  const hazardSnapshot: MockSnapshot = service.getSnapshot();
  const air: Device = findDevice(hazardSnapshot.devices, 'air-01');
  assert(air.status === DeviceStatus.FAULT && !air.enabled, '灾害应使空气循环真实故障停机');
  assert(air.faultCode.length > 0, '灾害应写入真实故障码');
  assert(hazardSnapshot.environment.oxygen < before.environment.oxygen, '灾害应降低氧气');
  assert(hazardSnapshot.survival.index < before.survival.index, '灾害应降低动态生存指数');
  assert(countActive(hazardSnapshot.events, EventType.AIR_CIRCULATION_FAILURE) === 1, '活动灾害事件应唯一');
  assert(
    hazardSnapshot.diagnoses.some((item) => item.affectedDeviceId === 'air-01'),
    '诊断应指向实际故障设备'
  );

  const maxLogId: number = await maxSimulationLogId(service);
  const tick = await service.runSimulationTick();
  assert(tick.success, `活动灾害周期应成功：${tick.message}`);
  const afterTick: MockSnapshot = service.getSnapshot();
  assert(countActive(afterTick.events, EventType.AIR_CIRCULATION_FAILURE) === 1, '多周期后不得重复创建同一灾害');
  assert(countActive(afterTick.events, EventType.DEVICE_FAULT, 'air-01') === 0, '活动灾害不得再生成重复设备故障事件');
  assert(countActive(afterTick.events, EventType.ENVIRONMENT_ANOMALY) <= 1, '环境异常事件应按类型去重');
  for (const metric of [MetricKey.POWER, MetricKey.WATER, MetricKey.FOOD, MetricKey.FUEL]) {
    assert(
      countActive(afterTick.events, EventType.RESOURCE_SHORTAGE, `resource:${metric}`) <= 1,
      `资源短缺事件不得重复：${metric}`
    );
  }
  const newLogs: OperationLog[] = (await service.getSimulationLogs(80)).filter((log: OperationLog) => log.id > maxLogId);
  const seen: string[] = [];
  for (const log of newLogs) {
    const key: string = `${log.createdAt}|${log.category}|${log.message}|${log.detail}`;
    assert(seen.indexOf(key) < 0, `同一周期不应写入重复仿真日志：${log.message}`);
    seen.push(key);
  }
  pass('A05 正常：灾害真实影响设备/环境/生存指数，且事件与仿真日志不重复');
}

async function maxSimulationLogId(service: MockService): Promise<number> {
  const logs: OperationLog[] = await service.getSimulationLogs(200);
  let maxId: number = 0;
  for (const log of logs) {
    if (log.id > maxId) {
      maxId = log.id;
    }
  }
  return maxId;
}

async function testA06HazardRecovery(service: MockService): Promise<void> {
  const before: MockSnapshot = service.getSnapshot();
  const event: DisasterEvent = findActiveEvent(before.events, EventType.AIR_CIRCULATION_FAILURE);
  const resolve = await service.resolveEvent(event.id);
  assert(resolve.success, `空气循环灾害应可处置：${resolve.message}`);
  const after: MockSnapshot = service.getSnapshot();
  const air: Device = findDevice(after.devices, 'air-01');
  assert(air.status !== DeviceStatus.FAULT && air.faultCode.length === 0, '处置后空气循环应离开故障');
  const resolved: DisasterEvent | undefined = after.events.find((item: DisasterEvent) => item.id === event.id);
  assert(resolved !== undefined && resolved.status === EventStatus.RESOLVED, '处置后灾害事件应关闭');
  assert(resolved !== undefined && resolved.resolution.length > 0, '处置后应记录真实处置说明');
  assert(after.survival.index >= before.survival.index, '处置后生存指数应恢复或持平');
  assert((await service.getOperationLogs(100)).some((log: OperationLog) =>
    log.message.indexOf('应急处置完成') >= 0), '处置应写入关键操作记录');
  pass('A06 正常：灾害应急处置真实修复设备并恢复生存指数');
}

function testA07RunModeAffectsConsumption(): void {
  const eco: SimulationTickResult = simulate(baseDevices(), makeEnvironment(), makeResources(), [], [], makeConfig(RunMode.ECO));
  const normal: SimulationTickResult = simulate(baseDevices(), makeEnvironment(), makeResources(), [], [], makeConfig(RunMode.NORMAL));
  const emergency: SimulationTickResult = simulate(baseDevices(), makeEnvironment(), makeResources(), [], [], makeConfig(RunMode.EMERGENCY));
  assert(eco.energy.consumedKwh < normal.energy.consumedKwh, '节能模式应降低耗电量');
  assert(emergency.energy.consumedKwh > normal.energy.consumedKwh, '紧急模式应提高耗电量');
  assert(eco.resources.fuel > emergency.resources.fuel, '节能模式应降低燃料消耗');
  pass('A07 正常：运行模式改变设备耗电与燃料消耗');
}

async function testA08Persistence(service: MockService, context: common.Context): Promise<void> {
  const live: MockSnapshot = service.getSnapshot();
  const liveHistoryCount: number = (await service.getDeviceHistory(200)).length;
  const restored: MockService = new MockService();
  restored.setContext(context);
  await restored.initialize();
  const snapshot: MockSnapshot = restored.getSnapshot();
  assert(snapshot.simulation.tickCount === live.simulation.tickCount, '重启后应恢复仿真周期');
  assert(snapshot.devices.length === live.devices.length, '重启后设备数量应恢复');
  assert(snapshot.rules.length === live.rules.length, '重启后规则数量应恢复');
  assert(snapshot.events.length === live.events.length, '重启后事件历史应恢复');
  assert(snapshot.baseConfig.baseName === live.baseConfig.baseName, '重启后基地设置应恢复');
  assert(snapshot.survival.index === live.survival.index, '重启后生存指数应保持一致');
  assert((await restored.getDeviceHistory(200)).length >= liveHistoryCount, '重启后设备历史应恢复');
  assert((await restored.getSimulationLogs(100)).length > 0, '重启后仿真日志应恢复');
  assert((await restored.getOperationLogs(100)).length > 0, '重启后操作记录应恢复');
  const simulationLogs: OperationLog[] = await restored.getSimulationLogs(100);
  const operationLogs: OperationLog[] = await restored.getOperationLogs(100);
  assert(simulationLogs.every((log: OperationLog) => log.source === LogSource.SIMULATION), '仿真日志来源应保持');
  assert(operationLogs.every((log: OperationLog) => log.source === LogSource.OPERATION), '操作记录来源应保持');
  pass('A08 正常：设备、规则、事件、设置、生存指数与日志重启后正确恢复');
}

async function testA09SchedulerLifecycle(service: MockService): Promise<void> {
  const simulation: SimulationService = SimulationService.getInstance();
  simulation.stop();
  assert(!simulation.isRunning(), '初始应处于暂停状态');
  simulation.start();
  assert(simulation.isRunning(), '启动后应处于运行状态');
  simulation.start();
  assert(simulation.isRunning(), '重复启动不应进入第二个运行状态');
  await delay(100);
  simulation.stop();
  assert(!simulation.isRunning(), '停止后应处于暂停状态');
  const stoppedTick: number = service.getSnapshot().simulation.tickCount;
  await delay(140);
  assert(service.getSnapshot().simulation.tickCount === stoppedTick, '停止后定时器不得继续推进周期');
  assert(!service.getSnapshot().simulation.running, '停止后快照应反映暂停状态');
  pass('A09 正常：统一调度启动幂等、停止释放定时器');
}

async function testB01ResourceBoundary(service: MockService): Promise<void> {
  const exact = await service.restock(MetricKey.WATER, AppLimits.WATER_MAX);
  assert(exact.success, `边界补给量应成功：${exact.message}`);
  assert(service.getSnapshot().resources.water <= AppLimits.WATER_MAX, '补给不得超过容量');
  assert(service.getSnapshot().resources.water === AppLimits.WATER_MAX, '满容量补给应钳制到容量');
  const tooLarge = await service.restock(MetricKey.WATER, AppLimits.WATER_MAX + 1);
  assert(!tooLarge.success, '超过容量的补给量应被拒绝');
  const zero = await service.restock(MetricKey.WATER, 0);
  assert(!zero.success, '零补给量应被拒绝');
  pass('B01 边界：资源补给容量、超限与零值边界');
}

async function testB02DuplicateHazard(service: MockService): Promise<void> {
  const first = await service.triggerHazard(EventType.WATER_SYSTEM_FAILURE);
  assert(first.success, `首次净水故障应成功：${first.message}`);
  const second = await service.triggerHazard(EventType.WATER_SYSTEM_FAILURE);
  assert(!second.success, '同一活动灾害不得重复触发');
  assert(countActive(service.getSnapshot().events, EventType.WATER_SYSTEM_FAILURE) === 1, '重复触发不得增加事件');
  const active: DisasterEvent = findActiveEvent(service.getSnapshot().events, EventType.WATER_SYSTEM_FAILURE);
  const resolve = await service.resolveEvent(active.id);
  assert(resolve.success, '边界测试后应可处置灾害');
  pass('B02 边界：同一活动灾害重复触发被拒绝');
}

function testB03SurvivalCapBoundary(): void {
  const resources: ResourceState = makeResources();
  const environment: EnvironmentState = makeEnvironment();
  environment.oxygen = 17.9;
  const statuses = MockAnalytics.buildResourceStatuses(resources, {
    powerProduced: 5,
    powerConsumed: 2,
    waterProduced: 4,
    waterConsumed: 2,
    foodProduced: 2,
    foodConsumed: 1,
    fuelConsumed: 1
  });
  const assessment = MockAnalytics.computeSurvival(baseDevices(), resources, environment, [], statuses);
  assert(assessment.index <= 35, `氧气低于 18% 时生存指数应受 35 上限约束，实际 ${assessment.index}`);
  assert(assessment.degradationCap === 35, '降级上限应记录为 35');
  assert(assessment.degradationReasons.length > 0, '降级原因应包含实际氧气条件');
  pass('B03 边界：严重低氧触发生存指数降级上限');
}

async function testB04EmptyQueries(service: MockService): Promise<void> {
  assert((await service.getDeviceHistory(0)).length === 0, '设备历史 limit=0 应返回空');
  assert((await service.getSimulationLogs(0)).length === 0, '仿真日志 limit=0 应返回空');
  assert((await service.getOperationLogs(0)).length === 0, '操作记录 limit=0 应返回空');
  pass('B04 边界：零条数历史与日志查询安全返回空');
}

async function testC01DuplicateRules(service: MockService): Promise<void> {
  const input: AddRuleInput = {
    name: '阶段六重复测试规则',
    metric: MetricKey.CO2,
    compareOperator: ComparisonOperator.GT,
    threshold: 1500,
    targetDeviceId: 'air-01',
    ruleAction: RuleAction.TURN_ON,
    cooldownSeconds: 60
  };
  const created = await service.addRule(input);
  assert(created.success, `唯一规则应创建成功：${created.message}`);
  const rule: AutomationRule | undefined = service.getSnapshot().rules.find((item: AutomationRule) =>
    item.name === '阶段六重复测试规则');
  assert(rule !== undefined, '新增规则应出现在快照');
  if (rule === undefined) {
    return;
  }
  const sameCondition: AddRuleInput = {
    name: '阶段六重复测试规则副本',
    metric: MetricKey.CO2,
    compareOperator: ComparisonOperator.GT,
    threshold: 1500,
    targetDeviceId: 'air-01',
    ruleAction: RuleAction.TURN_ON,
    cooldownSeconds: 120
  };
  const duplicateCondition = await service.addRule(sameCondition);
  assert(!duplicateCondition.success, '相同触发条件的规则应被拒绝');
  const sameName: AddRuleInput = {
    name: '阶段六重复测试规则',
    metric: MetricKey.CO2,
    compareOperator: ComparisonOperator.GT,
    threshold: 1600,
    targetDeviceId: 'air-01',
    ruleAction: RuleAction.TURN_ON,
    cooldownSeconds: 60
  };
  const duplicateName = await service.addRule(sameName);
  assert(!duplicateName.success, '同名规则应被拒绝');
  const updateToSeedCondition: AddRuleInput = {
    name: '阶段六重复测试规则',
    metric: MetricKey.OXYGEN,
    compareOperator: ComparisonOperator.LT,
    threshold: 19.5,
    targetDeviceId: 'air-01',
    ruleAction: RuleAction.TURN_ON,
    cooldownSeconds: 60
  };
  const duplicateUpdate = await service.updateRule(rule.id, updateToSeedCondition);
  assert(!duplicateUpdate.success, '更新为已存在的条件应被拒绝');
  assert(service.getSnapshot().rules.length === 5, '重复规则失败不应改变规则数量');
  const remove = await service.deleteRule(rule.id);
  assert(remove.success, '测试规则应可删除');
  assert(service.getSnapshot().rules.length === 4, '删除后规则数量应恢复');
  pass('C01 异常：重复规则、同名规则与重复更新均被拒绝');
}

async function testC02DuplicateDrill(service: MockService): Promise<void> {
  const first = await service.createDrillEvent();
  assert(first.success, `首次演练应成功：${first.message}`);
  const second = await service.createDrillEvent();
  assert(!second.success, '活动演练存在时不得重复发起');
  const active: DisasterEvent = findActiveEvent(service.getSnapshot().events, EventType.DRILL);
  const resolve = await service.resolveEvent(active.id);
  assert(resolve.success, '演练应可结束');
  pass('C02 异常：重复应急演练被拒绝');
}

async function testC03ListenerIsolation(service: MockService): Promise<void> {
  let observed: number = 0;
  const throwing: MockListener = (snapshot: MockSnapshot): void => {
    throw new Error(`故意抛错 ${snapshot.updatedAt}`);
  };
  const observer: MockListener = (snapshot: MockSnapshot): void => {
    if (snapshot.devices.length > 0) {
      observed += 1;
    }
  };
  service.subscribe(throwing);
  service.subscribe(observer);
  service.subscribe(observer);
  const first = await service.restock(MetricKey.WATER, 1);
  assert(first.success, '监听器异常不得影响业务操作');
  const afterFirst: number = observed;
  assert(afterFirst === 1, `重复订阅同一监听器只应通知一次，实际 ${afterFirst}`);
  const second = await service.restock(MetricKey.WATER, 1);
  assert(second.success, '第二次业务操作应正常');
  assert(observed === afterFirst + 1, '正常监听器应继续收到通知');
  service.unsubscribe(observer);
  const beforeUnsubscribe: number = observed;
  const third = await service.restock(MetricKey.WATER, 1);
  assert(third.success, '取消订阅后业务操作应正常');
  assert(observed === beforeUnsubscribe, '取消订阅后不得再收到通知');
  service.unsubscribe(throwing);
  pass('C03 异常：监听器抛错被隔离，订阅去重且可正确释放');
}

async function testC04ConcurrentTick(service: MockService): Promise<void> {
  const first: Promise<ActionResult> = service.runSimulationTick();
  const second: Promise<ActionResult> = service.runSimulationTick();
  const results: ActionResult[] = await Promise.all([first, second]);
  const successCount: number = results.filter((result: ActionResult) => result.success).length;
  const failureCount: number = results.filter((result: ActionResult) => !result.success).length;
  assert(successCount === 1, `并发周期应只有一个成功，实际 ${successCount}`);
  assert(failureCount === 1, `并发周期应有一个被拒绝，实际 ${failureCount}`);
  pass('C04 异常：并发仿真周期重入被拒绝');
}

function testC05MissingHazardTarget(): void {
  const result: HazardTriggerResult = HazardEngine.trigger(
    EventType.GENERATOR_FAILURE,
    [],
    makeEnvironment(),
    makeResources(),
    1000
  );
  assert(!result.success, '缺少目标设备的灾害应失败');
  assert(result.event === null, '失败灾害不应生成事件');
  pass('C05 异常：灾害目标设备缺失时安全失败');
}

async function testD01DuplicateInitialization(service: MockService): Promise<void> {
  const before: MockSnapshot = service.getSnapshot();
  await service.initialize();
  await service.initialize();
  const after: MockSnapshot = service.getSnapshot();
  assert(after.devices.length === before.devices.length, '重复初始化不得增加设备');
  assert(after.rules.length === before.rules.length, '重复初始化不得增加规则');
  assert(after.events.length === before.events.length, '重复初始化不得增加事件');
  pass('D01 持久化：并发/重复初始化不重复写入默认数据');
}

async function testD02Reset(service: MockService): Promise<void> {
  const result = await service.reset();
  assert(result.success, `重置应成功：${result.message}`);
  const snapshot: MockSnapshot = service.getSnapshot();
  assert(snapshot.devices.length === 8, '重置后应恢复 8 台设备');
  assert(snapshot.rules.length === 4, '重置后应恢复 4 条规则');
  assert(snapshot.events.length === 2, '重置后应恢复 2 起事件');
  assert(snapshot.simulation.tickCount === 0, '重置后仿真周期应归零');
  assert((await service.getDeviceHistory(100)).length === 8, '重置后应重建设备基线历史');
  pass('D02 持久化：用户重置恢复默认数据并重建设备历史');
}

async function testE01RuleEnvironmentChain(service: MockService): Promise<void> {
  const preset = await service.applyEnvironmentPreset(EnvironmentPreset.LOW_OXYGEN);
  assert(preset.success, '跨模块联动低氧预设应成功');
  const airOff = await service.toggleDevice('air-01');
  assert(airOff.success, '跨模块联动应可关闭空气循环');
  const firstTick = await service.runSimulationTick();
  assert(firstTick.success, `低氧联动首周期应成功：${firstTick.message}`);
  const afterRule: MockSnapshot = service.getSnapshot();
  assert(findDevice(afterRule.devices, 'air-01').enabled, '规则应触发空气循环启动');
  const oxygenAfterRule: number = afterRule.environment.oxygen;
  const secondTick = await service.runSimulationTick();
  assert(secondTick.success, `低氧联动次周期应成功：${secondTick.message}`);
  const afterImprove: MockSnapshot = service.getSnapshot();
  assert(afterImprove.environment.oxygen >= oxygenAfterRule, '空气循环运行后氧气应改善');
  assert(findDevice(afterImprove.devices, 'air-01').status === DeviceStatus.RUNNING, '空气循环应持续运行');
  await service.applyEnvironmentPreset(EnvironmentPreset.NORMAL);
  await service.runSimulationTick();
  pass('E01 联动：低氧环境 → 规则触发 → 空气循环运行 → 氧气改善');
}

async function testE02DeviceEnergyChain(service: MockService): Promise<void> {
  const before: MockSnapshot = service.getSnapshot();
  assert(before.latestEnergy !== null, '联动测试前应有能耗记录');
  const lightOn: boolean = findDevice(before.devices, 'light-01').enabled;
  if (!lightOn) {
    await service.toggleDevice('light-01');
  }
  await service.runSimulationTick();
  const withLight: MockSnapshot = service.getSnapshot();
  const energyWithLight: number = withLight.latestEnergy !== null ? withLight.latestEnergy.consumedKwh : 0;
  const toggle = await service.toggleDevice('light-01');
  assert(toggle.success, '关闭照明应成功');
  const tick = await service.runSimulationTick();
  assert(tick.success, '关闭照明后的周期应成功');
  const after: MockSnapshot = service.getSnapshot();
  const energyWithoutLight: number = after.latestEnergy !== null ? after.latestEnergy.consumedKwh : 0;
  assert(energyWithoutLight < energyWithLight, '关闭照明后能耗应下降');
  const restore = await service.toggleDevice('light-01');
  assert(restore.success, '测试后应恢复照明');
  pass('E02 联动：设备开关 → 能耗记录 → 资源状态');
}

async function testE03HazardChain(service: MockService): Promise<void> {
  const before: MockSnapshot = service.getSnapshot();
  const trigger = await service.triggerHazard(EventType.WATER_SYSTEM_FAILURE);
  assert(trigger.success, '净水系统故障应触发');
  const hazard: MockSnapshot = service.getSnapshot();
  assert(findDevice(hazard.devices, 'water-01').status === DeviceStatus.FAULT, '净水系统应故障');
  assert(hazard.survival.index < before.survival.index, '灾害应通过生存指数反映影响');
  assert(hazard.diagnoses.some((item) => item.affectedDeviceId === 'water-01'), '诊断应关联净水设备');
  assert(countActive(hazard.events, EventType.WATER_SYSTEM_FAILURE) === 1, '灾害事件应唯一');
  const active: DisasterEvent = findActiveEvent(hazard.events, EventType.WATER_SYSTEM_FAILURE);
  const resolve = await service.resolveEvent(active.id);
  assert(resolve.success, '净水灾害应可处置');
  const recovered: MockSnapshot = service.getSnapshot();
  assert(findDevice(recovered.devices, 'water-01').status !== DeviceStatus.FAULT, '处置后净水设备应恢复');
  assert(countActive(recovered.events, EventType.WATER_SYSTEM_FAILURE) === 0, '处置后灾害事件应关闭');
  pass('E03 联动：灾害 → 设备故障 → 诊断 → 生存指数 → 应急处置');
}

async function testE04LogsAndHistory(service: MockService): Promise<void> {
  const simulationLogs: OperationLog[] = await service.getSimulationLogs(100);
  const operationLogs: OperationLog[] = await service.getOperationLogs(100);
  assert(simulationLogs.every((log: OperationLog) => log.source === LogSource.SIMULATION), '仿真日志来源应分离');
  assert(operationLogs.every((log: OperationLog) => log.source === LogSource.OPERATION), '操作记录来源应分离');
  assert(operationLogs.some((log: OperationLog) => log.message.indexOf('灾害触发') >= 0), '灾害触发应写入操作记录');
  assert((await service.getDeviceHistory(200)).some((row) => row.deviceId === 'water-01'), '设备历史应包含净水设备');
  pass('E04 联动：灾害与处置写入仿真日志、操作记录和设备历史');
}

async function main(): Promise<void> {
  const context: common.Context = { name: 'stage6-test' };
  const service: MockService = MockService.getInstance();
  await testA01BootstrapAndData(service, context);
  testA02DeviceSwitchAffectsConsumption();
  testA03DeviceOperationAffectsEnvironment();
  await testA04RuleTriggersDevice(service);
  await testA05HazardAndDuplicatePrevention(service);
  await testA06HazardRecovery(service);
  testA07RunModeAffectsConsumption();
  await testA08Persistence(service, context);
  await testA09SchedulerLifecycle(service);
  await testB01ResourceBoundary(service);
  await testB02DuplicateHazard(service);
  testB03SurvivalCapBoundary();
  await testB04EmptyQueries(service);
  await testC01DuplicateRules(service);
  await testC02DuplicateDrill(service);
  await testC03ListenerIsolation(service);
  await testC04ConcurrentTick(service);
  testC05MissingHazardTarget();
  await testD01DuplicateInitialization(service);
  await testD02Reset(service);
  await testE01RuleEnvironmentChain(service);
  await testE02DeviceEnergyChain(service);
  await testE03HazardChain(service);
  await testE04LogsAndHistory(service);
  console.log(`STAGE6_TESTS_PASSED scenarios=${passedScenarios.length} checks=${checks}`);
}

main().catch((error: unknown) => {
  const message: string = error instanceof Error ? error.message : String(error);
  console.error(`STAGE6_TESTS_FAILED: ${message}`);
  process.exitCode = 1;
});
