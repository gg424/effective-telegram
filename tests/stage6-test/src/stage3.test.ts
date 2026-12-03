import { common } from '@kit.AbilityKit';
import { __test } from '@kit.ArkData';
import { AppConstants } from './common/constants/AppConstants';
import { AppDatabase } from './database/AppDatabase';
import { AutomationRule } from './models/AutomationRule';
import { BaseConfig } from './models/BaseConfig';
import { Device } from './models/Device';
import {
  ComparisonOperator,
  DeviceStatus,
  DeviceType,
  EventStatus,
  MetricKey,
  RuleAction,
  RunMode
} from './models/Enums';
import { AddDeviceInput, AddRuleInput, MockSnapshot } from './models/MockSnapshot';
import { AutomationRuleRepository } from './repositories/AutomationRuleRepository';
import { DeviceRepository } from './repositories/DeviceRepository';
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

function requireDevice(snapshot: MockSnapshot, id: string): Device {
  const device: Device | undefined = snapshot.devices.find((item: Device) => item.id === id);
  if (device === undefined) {
    throw new Error(`测试设备不存在：${id}`);
  }
  return device;
}

function requireRule(snapshot: MockSnapshot, name: string): AutomationRule {
  const rule: AutomationRule | undefined = snapshot.rules.find((item: AutomationRule) => item.name === name);
  if (rule === undefined) {
    throw new Error(`测试规则不存在：${name}`);
  }
  return rule;
}

async function main(): Promise<void> {
  __test.reset();
  const context: common.Context = { name: 'stage3-test' };

  const first = new MockService();
  first.setContext(context);
  await Promise.all([first.initialize(), first.initialize()]);
  const firstSnapshot: MockSnapshot = first.getSnapshot();
  assert(first.isInitialized(), '首次启动后服务应处于已初始化状态');
  assert(firstSnapshot.devices.length === 8, `首次启动应有 8 台设备，实际 ${firstSnapshot.devices.length}`);
  assert(firstSnapshot.rules.length === 4, `首次启动应有 4 条规则，实际 ${firstSnapshot.rules.length}`);
  assert(firstSnapshot.events.length === 2, `首次启动应有 2 起事件，实际 ${firstSnapshot.events.length}`);
  assert(firstSnapshot.resources.water === 320, '首次启动水资源应为 320');
  assert(firstSnapshot.baseConfig.baseName === AppConstants.DEFAULT_BASE_NAME, '首次启动应使用默认基地名称');
  assert(__test.getOpenCalls() === 1, `并发初始化只应打开一次数据库，实际 ${__test.getOpenCalls()} 次`);
  assert(__test.getTableRowCount('devices') === 8, '数据库中应有 8 台设备');
  assert(__test.getTableRowCount('automation_rules') === 4, '数据库中应有 4 条规则');
  assert(__test.getTableRowCount('events') === 2, '数据库中应有 2 起事件');
  assert(
    __test.getRawValue('ark_meta', 'key', 'seed_completed', 'value') === '1',
    '首次启动后应写入初始化标记'
  );
  const firstEnvHistory = await first.getEnvironmentHistory(10);
  const firstResourceHistory = await first.getResourceHistory(10);
  const firstLogs = await first.getRecentLogs(20);
  assert(firstEnvHistory.length >= 1, '首次启动应写入环境历史');
  assert(firstResourceHistory.length >= 1, '首次启动应写入资源历史');
  assert(firstLogs.length >= 2, '首次启动应写入初始化与就绪日志');
  pass('首次启动：默认数据、历史、日志与初始化标记');

  const second = new MockService();
  second.setContext(context);
  await second.initialize();
  assert(second.getSnapshot().devices.length === 8, '重复启动不应重复插入设备');
  assert(__test.getTableRowCount('devices') === 8, '重复启动后设备表仍应为 8 行');
  assert(__test.getTableRowCount('automation_rules') === 4, '重复启动后规则表仍应为 4 行');
  assert(__test.getTableRowCount('events') === 2, '重复启动后事件表仍应为 2 行');
  assert(__test.getOpenCalls() === 1, '重复启动应复用已打开的数据库');
  pass('重复启动：不会重复初始化默认数据');

  const toggleResult = await first.toggleDevice('light-01');
  assert(toggleResult.success, `关闭照明应成功：${toggleResult.message}`);
  const addDeviceInput: AddDeviceInput = {
    name: '备用发电机',
    type: DeviceType.GENERATOR,
    powerDrawWatts: 150,
    powerOutputWatts: 1200
  };
  const addDeviceResult = await first.addDevice(addDeviceInput);
  assert(addDeviceResult.success, `新增设备应成功：${addDeviceResult.message}`);
  const addRuleInput: AddRuleInput = {
    name: '测试联动规则',
    metric: MetricKey.OXYGEN,
    compareOperator: ComparisonOperator.LT,
    threshold: 18.5,
    targetDeviceId: 'air-01',
    ruleAction: RuleAction.TURN_ON,
    cooldownSeconds: 60
  };
  const addRuleResult = await first.addRule(addRuleInput);
  assert(addRuleResult.success, `新增规则应成功：${addRuleResult.message}`);
  const resolveResult = await first.resolveEvent('evt-001');
  assert(resolveResult.success, `处理事件应成功：${resolveResult.message}`);
  const restockResult = await first.restock(MetricKey.WATER, 50);
  assert(restockResult.success, `资源补给应成功：${restockResult.message}`);
  const savedConfig: BaseConfig = {
    baseName: '持久化方舟',
    runMode: RunMode.EMERGENCY,
    simulationSpeed: 2,
    automationEnabled: false,
    notificationsEnabled: true
  };
  const saveConfigResult = await first.saveBaseConfig(savedConfig);
  assert(saveConfigResult.success, `保存基地设置应成功：${saveConfigResult.message}`);

  const modifiedSnapshot: MockSnapshot = first.getSnapshot();
  assert(modifiedSnapshot.devices.length === 9, '新增设备后应有 9 台设备');
  assert(requireDevice(modifiedSnapshot, 'light-01').status === DeviceStatus.IDLE, '照明应已停止');
  assert(modifiedSnapshot.rules.length === 5, '新增规则后应有 5 条规则');
  const addedRule: AutomationRule = requireRule(modifiedSnapshot, '测试联动规则');
  assert(addedRule.metric === MetricKey.OXYGEN, '新增规则指标应为氧气');
  const resolvedEvent = modifiedSnapshot.events.find((item) => item.id === 'evt-001');
  assert(resolvedEvent !== undefined && resolvedEvent.status === EventStatus.RESOLVED, 'evt-001 应已处理');
  assert(modifiedSnapshot.resources.water === 370, '补给后水资源应为 370');
  assert(modifiedSnapshot.baseConfig.baseName === '持久化方舟', '内存设置应更新为新基地名');
  assert(__test.getRawValue('devices', 'id', 'light-01', 'status') === 'idle', '设备状态应写入数据库');
  assert(
    __test.getRawValue('automation_rules', 'id', addedRule.id, 'name') === '测试联动规则',
    '新增规则应写入数据库'
  );
  assert(__test.getRawValue('resource_history', 'id', '2', 'water') === '370', '补给后的资源历史应写入数据库');
  pass('修改：设备、规则、事件、资源与设置已写入');

  const third = new MockService();
  third.setContext(context);
  await third.initialize();
  const restoredSnapshot: MockSnapshot = third.getSnapshot();
  assert(restoredSnapshot.devices.length === 9, `重启后应有 9 台设备，实际 ${restoredSnapshot.devices.length}`);
  assert(restoredSnapshot.rules.length === 5, `重启后应有 5 条规则，实际 ${restoredSnapshot.rules.length}`);
  assert(requireDevice(restoredSnapshot, 'light-01').status === DeviceStatus.IDLE, '重启后照明状态应保持停止');
  const restoredEvent = restoredSnapshot.events.find((item) => item.id === 'evt-001');
  assert(restoredEvent !== undefined && restoredEvent.status === EventStatus.RESOLVED, '重启后事件状态应保持已处理');
  assert(restoredSnapshot.resources.water === 370, '重启后水资源应保持 370');
  assert(restoredSnapshot.baseConfig.baseName === '持久化方舟', '重启后基地名称应恢复');
  assert(restoredSnapshot.baseConfig.runMode === RunMode.EMERGENCY, '重启后运行模式应恢复');
  assert(restoredSnapshot.baseConfig.simulationSpeed === 2, '重启后仿真速度应恢复');
  assert(restoredSnapshot.baseConfig.automationEnabled === false, '重启后自动化开关应恢复');
  assert(__test.getTableRowCount('devices') === 9, '重启后设备表不应重复增长');
  pass('重启恢复：修改后的数据与设置仍然存在');

  const missingDelete = await third.deleteRule('rule-not-exists');
  assert(!missingDelete.success, '删除不存在的规则应返回失败');
  const store = AppDatabase.getInstance().getStore();
  const ruleRepository = new AutomationRuleRepository(store);
  assert(!(await ruleRepository.deleteById('rule-not-exists')), '仓储删除不存在的规则应返回 false');
  const addedRuleId: string = requireRule(third.getSnapshot(), '测试联动规则').id;
  const deleteResult = await third.deleteRule(addedRuleId);
  assert(deleteResult.success, `删除已有规则应成功：${deleteResult.message}`);
  const deleteAgainResult = await third.deleteRule(addedRuleId);
  assert(!deleteAgainResult.success, '重复删除同一规则应返回失败');
  assert(third.getSnapshot().rules.length === 4, '删除测试规则后应恢复为 4 条规则');
  pass('删除：不存在与已删除的数据均安全返回失败');

  const emptyDeviceName = await third.addDevice({
    name: '   ',
    type: DeviceType.GENERATOR,
    powerDrawWatts: 100,
    powerOutputWatts: 500
  });
  assert(!emptyDeviceName.success, '空设备名称应被拒绝');
  const invalidPower = await third.addDevice({
    name: '非法功率设备',
    type: DeviceType.GENERATOR,
    powerDrawWatts: -1,
    powerOutputWatts: 500
  });
  assert(!invalidPower.success, '负运行功率应被拒绝');
  const unknownType = await third.addDevice({
    name: '未知类型设备',
    type: DeviceType.UNKNOWN,
    powerDrawWatts: 100,
    powerOutputWatts: 0
  });
  assert(!unknownType.success, '未知设备类型应被拒绝');
  const shortRuleName = await third.addRule({
    name: 'x',
    metric: MetricKey.OXYGEN,
    compareOperator: ComparisonOperator.LT,
    threshold: 18.5,
    targetDeviceId: 'air-01',
    ruleAction: RuleAction.TURN_ON,
    cooldownSeconds: 60
  });
  assert(!shortRuleName.success, '过短规则名称应被拒绝');
  const invalidThreshold = await third.addRule({
    name: '非法阈值规则',
    metric: MetricKey.OXYGEN,
    compareOperator: ComparisonOperator.LT,
    threshold: 30,
    targetDeviceId: 'air-01',
    ruleAction: RuleAction.TURN_ON,
    cooldownSeconds: 60
  });
  assert(!invalidThreshold.success, '超出范围的氧气阈值应被拒绝');
  const missingTarget = await third.addRule({
    name: '缺失目标规则',
    metric: MetricKey.OXYGEN,
    compareOperator: ComparisonOperator.LT,
    threshold: 18.5,
    targetDeviceId: 'missing-device',
    ruleAction: RuleAction.TURN_ON,
    cooldownSeconds: 60
  });
  assert(!missingTarget.success, '不存在的目标设备应被拒绝');
  const negativeRestock = await third.restock(MetricKey.WATER, -5);
  assert(!negativeRestock.success, '负数补给量应被拒绝');
  const unknownRestock = await third.restock(MetricKey.UNKNOWN, 10);
  assert(!unknownRestock.success, '未知资源类型应被拒绝');
  const emptyBaseName = await third.saveBaseConfig({
    baseName: ' ',
    runMode: RunMode.NORMAL,
    simulationSpeed: 1,
    automationEnabled: true,
    notificationsEnabled: true
  });
  assert(!emptyBaseName.success, '空基地名称应被拒绝');
  const invalidSpeed = await third.saveBaseConfig({
    baseName: '合法基地',
    runMode: RunMode.NORMAL,
    simulationSpeed: 99,
    automationEnabled: true,
    notificationsEnabled: true
  });
  assert(!invalidSpeed.success, '超范围仿真速度应被拒绝');
  assert(third.getSnapshot().devices.length === 9, '非法输入不应改变设备数量');
  assert(third.getSnapshot().rules.length === 4, '非法输入不应改变规则数量');
  assert(third.getSnapshot().resources.water === 370, '非法输入不应改变资源值');
  assert(third.getSnapshot().baseConfig.baseName === '持久化方舟', '非法输入不应覆盖已保存设置');
  pass('非法输入：名称、类型、阈值、目标、补给与设置均被拒绝');

  const historyCountBeforeFailure = (await third.getEnvironmentHistory(100)).length;
  __test.setFailWrites(true);
  const failedToggle = await third.toggleDevice('light-01');
  assert(!failedToggle.success, '数据库写入失败时应返回失败结果');
  assert(requireDevice(third.getSnapshot(), 'light-01').status === DeviceStatus.IDLE, '写入失败不应改变内存设备状态');
  assert(__test.getRawValue('devices', 'id', 'light-01', 'status') === 'idle', '写入失败不应改变数据库状态');
  const failedAddDevice = await third.addDevice({
    name: '写入失败设备',
    type: DeviceType.GENERATOR,
    powerDrawWatts: 100,
    powerOutputWatts: 500
  });
  assert(!failedAddDevice.success, '写入失败时新增设备应返回失败');
  assert(third.getSnapshot().devices.length === 9, '写入失败不应增加内存设备');
  const failedRefresh = await third.refresh();
  assert(!failedRefresh.success, '写入失败时刷新应返回失败');
  assert(
    (await third.getEnvironmentHistory(100)).length === historyCountBeforeFailure,
    '刷新失败不应写入环境历史'
  );
  const failedReset = await third.reset();
  assert(!failedReset.success, '写入失败时重置应返回失败');
  assert(third.getSnapshot().devices.length === 9, '重置失败不应清空已有设备');
  assert(__test.getTableRowCount('devices') === 9, '重置失败不应清空数据库设备');
  __test.setFailWrites(false);
  pass('数据库写入异常：返回失败且不清空已有数据');

  __test.setFailTransactions(true);
  const failedRefreshByTransaction = await third.refresh();
  assert(!failedRefreshByTransaction.success, '事务开启失败时刷新应返回失败');
  const failedResetByTransaction = await third.reset();
  assert(!failedResetByTransaction.success, '事务开启失败时重置应返回失败而不是抛出');
  assert(third.getSnapshot().devices.length === 9, '事务失败不应改变内存设备');
  assert(__test.getTableRowCount('devices') === 9, '事务失败不应改变数据库设备');
  __test.setFailTransactions(false);
  const recoveryToggle = await third.toggleDevice('light-01');
  assert(recoveryToggle.success, '数据库恢复后设备操作应重新成功');
  pass('数据库事务异常：失败可控且恢复后可继续写入');

  await AppDatabase.getInstance().close();
  const rowCountBeforeOpenFailure = __test.getTableRowCount('devices');
  __test.setFailOpen(true);
  const failing = new MockService();
  failing.setContext(context);
  let openFailureMessage: string = '';
  try {
    await failing.initialize();
  } catch (error) {
    openFailureMessage = error instanceof Error ? error.message : '未知错误';
  }
  assert(openFailureMessage.length > 0, '数据库打开失败应抛出错误供启动页显示');
  assert(
    __test.getTableRowCount('devices') === rowCountBeforeOpenFailure,
    '数据库打开失败不应删除已有设备'
  );
  __test.setFailOpen(false);
  const reopened = new MockService();
  reopened.setContext(context);
  await reopened.initialize();
  assert(reopened.getSnapshot().devices.length === 9, '数据库恢复后应重新载入已有 9 台设备');
  assert(reopened.getSnapshot().resources.water === 370, '数据库恢复后资源数据应仍然存在');
  assert(reopened.getSnapshot().baseConfig.baseName === '持久化方舟', '数据库恢复后设置应仍然存在');
  pass('数据库打开异常：启动失败但不丢数据，恢复后可重新载入');

  await AppDatabase.getInstance().close();
  __test.setVersion(99);
  const guarded = new MockService();
  guarded.setContext(context);
  let versionFailureMessage: string = '';
  try {
    await guarded.initialize();
  } catch (error) {
    versionFailureMessage = error instanceof Error ? error.message : '未知错误';
  }
  assert(versionFailureMessage.indexOf('高于应用支持版本') >= 0, '高版本数据库应被安全拒绝');
  assert(__test.getTableRowCount('devices') === 9, '高版本数据库被拒绝时不应清空数据');
  __test.setVersion(3);
  const recovered = new MockService();
  recovered.setContext(context);
  await recovered.initialize();
  assert(recovered.getSnapshot().devices.length === 9, '版本恢复后应重新载入 9 台设备');
  pass('数据库版本保护：拒绝高版本写入且保留数据');

  const emptyStore = AppDatabase.getInstance().getStore();
  const deviceRepository = new DeviceRepository(emptyStore);
  await deviceRepository.deleteAll();
  assert((await deviceRepository.findAll()).length === 0, '空设备表查询应返回空数组');
  assert((await deviceRepository.count()) === 0, '空设备表计数应为 0');
  assert((await deviceRepository.findById('gen-01')) === null, '空设备表按 ID 查询应返回 null');
  assert((await recovered.getRecentLogs(0)).length === 0, 'limit 为 0 的日志查询应返回空数组');
  assert((await recovered.getEnvironmentHistory(0)).length === 0, 'limit 为 0 的环境历史查询应返回空数组');
  pass('空数据查询：空表与零条数查询返回空结果');

  const resetResult = await recovered.reset();
  assert(resetResult.success, `恢复默认数据应成功：${resetResult.message}`);
  const resetSnapshot: MockSnapshot = recovered.getSnapshot();
  assert(resetSnapshot.devices.length === 8, '重置后应有 8 台设备');
  assert(resetSnapshot.rules.length === 4, '重置后应有 4 条规则');
  assert(resetSnapshot.events.length === 2, '重置后应有 2 起事件');
  assert(resetSnapshot.resources.water === 320, '重置后水资源应恢复为 320');
  assert(resetSnapshot.baseConfig.baseName === AppConstants.DEFAULT_BASE_NAME, '重置后基地名称应恢复默认');
  assert(__test.getTableRowCount('devices') === 8, '重置后数据库设备应恢复为 8 行');
  assert(__test.getTableRowCount('automation_rules') === 4, '重置后数据库规则应恢复为 4 行');
  assert(__test.getRawValue('devices', 'id', 'heat-01', 'status') === 'fault', '重置后应恢复故障设备默认状态');
  pass('重置：明确操作后恢复默认数据并重建历史');

  __test.setFailTransactions(true);
  const failedResetTransaction = await recovered.reset();
  assert(!failedResetTransaction.success, '事务开启失败时重置仍应返回失败');
  assert(recovered.getSnapshot().devices.length === 8, '事务失败的重置不应破坏默认数据');
  __test.setFailTransactions(false);
  __test.setFailWrites(true);
  const failedResetWrite = await recovered.reset();
  assert(!failedResetWrite.success, '写入失败时重置应返回失败');
  assert(recovered.getSnapshot().devices.length === 8, '写入失败的重置不应破坏已有数据');
  assert(__test.getTableRowCount('devices') === 8, '写入失败的重置不应清空数据库');
  __test.setFailWrites(false);
  const finalRefresh = await recovered.refresh();
  assert(finalRefresh.success, '异常恢复后刷新应重新成功');
  pass('重置异常：事务或写入失败均保留原数据');

  console.log(`STAGE3_TESTS_PASSED scenarios=${passedScenarios.length} checks=${checks}`);
}

main().catch((error: unknown) => {
  const message: string = error instanceof Error ? error.message : String(error);
  console.error(`STAGE3_TESTS_FAILED: ${message}`);
  process.exitCode = 1;
});
