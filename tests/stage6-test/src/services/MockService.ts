import { common } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { AppLimits } from '../common/constants/AppConstants';
import { SimulationConstants } from '../common/constants/SimulationConstants';
import { AppDatabase } from '../database/AppDatabase';
import { DatabaseSchema } from '../database/DatabaseSchema';
import { createMockBaseConfig, createMockDataBundle, MockDataBundle } from '../mock/MockData';
import { AutomationRule } from '../models/AutomationRule';
import { BaseConfig } from '../models/BaseConfig';
import { DashboardSummary, ResourceStatus } from '../models/DashboardSummary';
import { Device } from '../models/Device';
import { DeviceHistoryRecord } from '../models/DeviceHistoryRecord';
import { DiagnosisItem } from '../models/DiagnosisItem';
import { DisasterEvent } from '../models/DisasterEvent';
import { EnergyRecord } from '../models/EnergyRecord';
import { EnvironmentHistoryRecord } from '../models/EnvironmentHistoryRecord';
import {
  ComparisonOperator,
  DeviceStatus,
  DeviceType,
  EnvironmentPreset,
  EventSeverity,
  EventStatus,
  EventType,
  LogCategory,
  LogSource,
  MetricKey,
  RiskLevel,
  RuleAction,
  SurvivalLevel
} from '../models/Enums';
import { EnvironmentState } from '../models/EnvironmentState';
import {
  ActionResult,
  AddDeviceInput,
  AddRuleInput,
  MockListener,
  MockSnapshot
} from '../models/MockSnapshot';
import { OperationLog } from '../models/OperationLog';
import { ResourceFlow } from '../models/ResourceFlow';
import { ResourceHistoryRecord } from '../models/ResourceHistoryRecord';
import { ResourceState } from '../models/ResourceState';
import { SimulationStatus } from '../models/SimulationStatus';
import {
  SimulationTickInput,
  SimulationTickResult
} from '../models/SimulationStep';
import { StatisticsSummary } from '../models/StatisticsSummary';
import { SurvivalAssessment } from '../models/SurvivalAssessment';
import { AutomationRuleRepository } from '../repositories/AutomationRuleRepository';
import { DeviceHistoryRepository } from '../repositories/DeviceHistoryRepository';
import { DeviceRepository } from '../repositories/DeviceRepository';
import { EnergyRecordRepository } from '../repositories/EnergyRecordRepository';
import { EnvironmentHistoryRepository } from '../repositories/EnvironmentHistoryRepository';
import { EventRepository } from '../repositories/EventRepository';
import { MetaRepository } from '../repositories/MetaRepository';
import { OperationLogRepository } from '../repositories/OperationLogRepository';
import { ResourceHistoryRepository } from '../repositories/ResourceHistoryRepository';
import { SettingsRepository } from '../repositories/SettingsRepository';
import { toError } from '../utils/ErrorUtils';
import { Formatter } from '../utils/Formatter';
import { Logger } from '../utils/Logger';
import { Validator } from '../utils/Validation';
import { MockAnalytics } from './MockAnalytics';
import { DiagnosticsEngine } from './DiagnosticsEngine';
import { HazardEngine, HazardRecoveryResult, HazardTriggerResult } from './HazardEngine';
import { SimulationEngine } from './SimulationEngine';

const TAG: string = 'MockService';

export class MockService {
  private static instance: MockService | null = null;
  private database: AppDatabase = AppDatabase.getInstance();
  private context: common.Context | null = null;
  private deviceRepository: DeviceRepository | null = null;
  private ruleRepository: AutomationRuleRepository | null = null;
  private eventRepository: EventRepository | null = null;
  private environmentHistoryRepository: EnvironmentHistoryRepository | null = null;
  private resourceHistoryRepository: ResourceHistoryRepository | null = null;
  private operationLogRepository: OperationLogRepository | null = null;
  private metaRepository: MetaRepository | null = null;
  private settingsRepository: SettingsRepository | null = null;
  private energyRecordRepository: EnergyRecordRepository | null = null;
  private deviceHistoryRepository: DeviceHistoryRepository | null = null;
  private devices: Device[] = [];
  private environment: EnvironmentState = MockService.emptyEnvironment();
  private resources: ResourceState = MockService.emptyResources();
  private rules: AutomationRule[] = [];
  private events: DisasterEvent[] = [];
  private baseConfig: BaseConfig = createMockBaseConfig();
  private latestEnergy: EnergyRecord | null = null;
  private resourceFlow: ResourceFlow = MockService.emptyFlow();
  private simulationStatus: SimulationStatus = MockService.emptySimulationStatus();
  private tickInProgress: boolean = false;
  private listeners: MockListener[] = [];
  private snapshot: MockSnapshot = MockService.emptySnapshot();
  private initialized: boolean = false;
  private initPromise: Promise<void> | null = null;

  static getInstance(): MockService {
    if (MockService.instance === null) {
      MockService.instance = new MockService();
    }
    return MockService.instance;
  }

  setContext(context: common.Context): void {
    this.context = context;
    this.database.setContext(context);
  }

  subscribe(listener: MockListener): void {
    if (this.listeners.indexOf(listener) < 0) {
      this.listeners.push(listener);
    }
  }

  unsubscribe(listener: MockListener): void {
    const index: number = this.listeners.indexOf(listener);
    if (index >= 0) {
      this.listeners.splice(index, 1);
    }
  }

  getSnapshot(): MockSnapshot {
    return this.snapshot;
  }

  isInitialized(): boolean {
    return this.initialized;
  }

  initialize(context?: common.Context): Promise<void> {
    if (this.initialized) {
      return Promise.resolve();
    }
    if (this.initPromise !== null) {
      return this.initPromise;
    }
    const target: common.Context | null = context !== undefined ? context : this.context;
    if (target === null) {
      return Promise.reject(new Error('应用上下文尚未初始化，无法打开本地数据库'));
    }
    this.initPromise = this.doInitialize(target);
    this.initPromise.then(() => {
      this.initPromise = null;
    }).catch(() => {
      this.initPromise = null;
    });
    return this.initPromise;
  }

  async getRecentLogs(limit: number): Promise<OperationLog[]> {
    return this.getOperationLogRepository().findRecent(limit);
  }

  async getEnvironmentHistory(limit: number): Promise<EnvironmentHistoryRecord[]> {
    return this.getEnvironmentHistoryRepository().findRecent(limit);
  }

  async getResourceHistory(limit: number): Promise<ResourceHistoryRecord[]> {
    return this.getResourceHistoryRepository().findRecent(limit);
  }

  async getEnergyHistory(limit: number): Promise<EnergyRecord[]> {
    return this.getEnergyRecordRepository().findRecent(limit);
  }

  async getDeviceHistory(limit: number, deviceId: string = ''): Promise<DeviceHistoryRecord[]> {
    return this.getDeviceHistoryRepository().findRecent(limit, deviceId);
  }

  async getSimulationLogs(limit: number): Promise<OperationLog[]> {
    return this.getOperationLogRepository().findRecentBySource(LogSource.SIMULATION, limit);
  }

  async getOperationLogs(limit: number): Promise<OperationLog[]> {
    return this.getOperationLogRepository().findRecentBySource(LogSource.OPERATION, limit);
  }

  setSimulationRunning(running: boolean): void {
    if (this.simulationStatus.running === running) {
      return;
    }
    this.simulationStatus = {
      running: running,
      tickCount: this.simulationStatus.tickCount,
      simulatedHours: this.simulationStatus.simulatedHours,
      lastTickAt: this.simulationStatus.lastTickAt,
      lastDurationMs: this.simulationStatus.lastDurationMs,
      lastError: this.simulationStatus.lastError
    };
    this.rebuild();
  }

  async runSimulationTick(
    hoursPerTick: number = SimulationConstants.SIMULATED_HOURS_PER_TICK
  ): Promise<ActionResult> {
    if (!this.initialized) {
      return MockService.failure('本地数据尚未初始化');
    }
    if (this.tickInProgress) {
      return MockService.failure('仿真周期正在执行，请稍候');
    }
    this.tickInProgress = true;
    const startedAt: number = Date.now();
    const speed: number = this.baseConfig.simulationSpeed > 0
      ? this.baseConfig.simulationSpeed : 1;
    const simulatedHours: number = Math.max(0.1, hoursPerTick * speed);
    const nextTick: number = this.simulationStatus.tickCount + 1;
    const totalHours: number = this.simulationStatus.simulatedHours + simulatedHours;
    try {
      const input: SimulationTickInput = {
        devices: this.devices,
        environment: this.environment,
        resources: this.resources,
        rules: this.rules,
        events: this.events,
        config: this.baseConfig,
        tickIndex: nextTick,
        now: startedAt,
        simulatedHours: simulatedHours
      };
      const result: SimulationTickResult = SimulationEngine.step(input);
      await this.persistSimulation(result, nextTick, totalHours, this.devices);
      this.applySimulationResult(result, nextTick, totalHours, startedAt);
      return MockService.success(`仿真推进 ${Formatter.number(simulatedHours, 1)} 小时`);
    } catch (error) {
      const normalized: Error = toError(error);
      this.simulationStatus = {
        running: this.simulationStatus.running,
        tickCount: this.simulationStatus.tickCount,
        simulatedHours: this.simulationStatus.simulatedHours,
        lastTickAt: this.simulationStatus.lastTickAt,
        lastDurationMs: Date.now() - startedAt,
        lastError: normalized.message
      };
      this.rebuild();
      return this.databaseFailure(error);
    } finally {
      this.tickInProgress = false;
    }
  }

  async refresh(): Promise<ActionResult> {
    return this.runSimulationTick();
  }

  async triggerHazard(type: EventType): Promise<ActionResult> {
    if (!this.initialized) {
      return MockService.failure('本地数据尚未初始化');
    }
    if (this.tickInProgress) {
      return MockService.failure('仿真周期正在执行，请稍候再触发灾害');
    }
    if (!HazardEngine.isHazard(type)) {
      return MockService.failure('不支持的灾害类型');
    }
    for (const event of this.events) {
      if (event.status === EventStatus.ACTIVE && event.type === type) {
        return MockService.failure(`${event.title}仍在处理中，请先完成处置`);
      }
    }
    const now: number = Date.now();
    const definition = HazardEngine.definition(type);
    const result: HazardTriggerResult = HazardEngine.trigger(
      type,
      this.devices,
      this.environment,
      this.resources,
      now
    );
    if (!result.success || result.event === null) {
      return MockService.failure(result.message);
    }
    const event: DisasterEvent = result.event;
    const store = this.database.getStore();
    try {
      store.beginTransaction();
    } catch (error) {
      return this.databaseFailure(error);
    }
    try {
      for (const device of result.devices) {
        const beforeIndex: number = this.findDeviceIndex(device.id);
        if (beforeIndex < 0) {
          throw new Error(`灾害目标设备不存在：${device.id}`);
        }
        if (this.hasDeviceChanged(this.devices[beforeIndex], device)) {
          const changed: boolean = await this.getDeviceRepository().update(device);
          if (!changed) {
            throw new Error(`设备 ${device.id} 更新失败`);
          }
        }
      }
      await this.getEventRepository().insert(event);
      if (this.hasEnvironmentChanged(this.environment, result.environment)) {
        await this.getEnvironmentHistoryRepository().append(result.environment);
      }
      if (this.hasResourcesChanged(this.resources, result.resources)) {
        await this.getResourceHistoryRepository().append(result.resources);
      }
      await this.persistDeviceHistoryChanges(
        this.devices,
        result.devices,
        `灾害触发：${definition.title}`,
        now
      );
      await this.getOperationLogRepository().append(
        LogCategory.EVENT,
        `灾害触发：${definition.title}`,
        event.description,
        now,
        LogSource.OPERATION
      );
      store.commit();
    } catch (error) {
      this.rollbackQuietly(store);
      return this.databaseFailure(error);
    }

    this.devices = result.devices;
    this.environment = result.environment;
    this.resources = result.resources;
    this.events.unshift(event);
    this.rebuild();
    return MockService.success(`${definition.title}已触发，${event.description}`);
  }

  async toggleDevice(deviceId: string): Promise<ActionResult> {
    const index: number = this.findDeviceIndex(deviceId);
    if (index < 0) {
      return MockService.failure('设备不存在');
    }
    const device: Device = this.devices[index];
    if (device.status === DeviceStatus.FAULT) {
      return MockService.failure('设备处于故障状态，请先检修');
    }
    const enabled: boolean = !device.enabled;
    if (enabled) {
      const blockReason: string = this.enableBlockReason(device);
      if (blockReason.length > 0) {
        return MockService.failure(blockReason);
      }
    }
    const updated: Device = {
      id: device.id,
      name: device.name,
      type: device.type,
      enabled: enabled,
      powerDrawWatts: device.powerDrawWatts,
      powerOutputWatts: device.powerOutputWatts,
      health: device.health,
      status: enabled ? this.statusForEnabled(device.type) : DeviceStatus.IDLE,
      faultCode: device.faultCode,
      runtimeSeconds: device.runtimeSeconds,
      lastUpdatedAt: Date.now()
    };
    try {
      const changed: boolean = await this.getDeviceRepository().update(updated);
      if (!changed) {
        return MockService.failure('设备不存在或已被删除');
      }
      this.devices[index] = updated;
      await this.appendLog(LogCategory.DEVICE, `${device.name}已${enabled ? '启动' : '停止'}`, `设备 ${device.id}`);
      await this.appendDeviceHistorySafe(updated, `手动${enabled ? '启动' : '停止'}`);
      this.rebuild();
      return MockService.success(`${device.name}已${enabled ? '启动' : '停止'}`);
    } catch (error) {
      return this.databaseFailure(error);
    }
  }

  async repairDevice(deviceId: string): Promise<ActionResult> {
    const index: number = this.findDeviceIndex(deviceId);
    if (index < 0) {
      return MockService.failure('设备不存在');
    }
    const device: Device = this.devices[index];
    if (
      device.status !== DeviceStatus.FAULT &&
      device.health >= SimulationConstants.DEVICE_MAINTENANCE_THRESHOLD
    ) {
      return MockService.failure('该设备当前无需检修');
    }
    const maintenance: boolean = device.status !== DeviceStatus.FAULT;
    const updated: Device = {
      id: device.id,
      name: device.name,
      type: device.type,
      enabled: device.enabled,
      powerDrawWatts: device.powerDrawWatts,
      powerOutputWatts: device.powerOutputWatts,
      health: Math.min(100, device.health + SimulationConstants.DEVICE_REPAIR_HEALTH),
      status: device.enabled ? this.statusForEnabled(device.type) : DeviceStatus.IDLE,
      faultCode: '',
      runtimeSeconds: device.runtimeSeconds,
      lastUpdatedAt: Date.now()
    };
    try {
      const changed: boolean = await this.getDeviceRepository().update(updated);
      if (!changed) {
        return MockService.failure('设备不存在或已被删除');
      }
      this.devices[index] = updated;
      await this.appendLog(
        LogCategory.DEVICE,
        `${device.name}${maintenance ? '维护' : '检修'}完成`,
        `设备 ${device.id}`
      );
      await this.appendDeviceHistorySafe(updated, maintenance ? '预防性维护' : '故障检修');
      this.rebuild();
      return MockService.success(`${device.name}${maintenance ? '维护' : '检修'}完成`);
    } catch (error) {
      return this.databaseFailure(error);
    }
  }

  async addDevice(input: AddDeviceInput): Promise<ActionResult> {
    const nameCheck = Validator.deviceName(input.name);
    if (!nameCheck.valid) {
      return MockService.failure(nameCheck.message);
    }
    if (input.type === DeviceType.UNKNOWN) {
      return MockService.failure('请选择设备类型');
    }
    const drawCheck = Validator.range(input.powerDrawWatts, 0, 5000, '运行功率');
    if (!drawCheck.valid) {
      return MockService.failure(drawCheck.message);
    }
    const outputWatts: number = input.type === DeviceType.GENERATOR
      ? Math.max(0, Math.min(20000, input.powerOutputWatts))
      : 0;
    const now: number = Date.now();
    const device: Device = {
      id: `device-${now}-${this.devices.length + 1}`,
      name: input.name.trim(),
      type: input.type,
      enabled: true,
      powerDrawWatts: input.powerDrawWatts,
      powerOutputWatts: outputWatts,
      health: 100,
      status: this.statusForEnabled(input.type),
      faultCode: '',
      runtimeSeconds: 0,
      lastUpdatedAt: now
    };
    try {
      await this.getDeviceRepository().insert(device);
      this.devices.push(device);
      await this.appendLog(LogCategory.DEVICE, `${device.name}已接入基地`, `设备 ${device.id}`);
      await this.appendDeviceHistorySafe(device, '设备接入');
      this.rebuild();
      return MockService.success(`${device.name}已接入基地`);
    } catch (error) {
      return this.databaseFailure(error);
    }
  }

  async setRuleEnabled(ruleId: string, enabled: boolean): Promise<ActionResult> {
    const index: number = this.findRuleIndex(ruleId);
    if (index < 0) {
      return MockService.failure('自动化规则不存在');
    }
    const rule: AutomationRule = this.rules[index];
    const updated: AutomationRule = {
      id: rule.id,
      name: rule.name,
      metric: rule.metric,
      compareOperator: rule.compareOperator,
      threshold: rule.threshold,
      targetDeviceId: rule.targetDeviceId,
      ruleAction: rule.ruleAction,
      priority: rule.priority,
      cooldownSeconds: rule.cooldownSeconds,
      enabled: enabled,
      lastTriggeredAt: rule.lastTriggeredAt,
      triggerCount: rule.triggerCount,
      createdAt: rule.createdAt
    };
    try {
      const changed: boolean = await this.getRuleRepository().update(updated);
      if (!changed) {
        return MockService.failure('自动化规则不存在或已被删除');
      }
      this.rules[index] = updated;
      await this.appendLog(LogCategory.AUTOMATION, `${rule.name}已${enabled ? '启用' : '停用'}`, `规则 ${rule.id}`);
      this.rebuild();
      return MockService.success(`${rule.name}已${enabled ? '启用' : '停用'}`);
    } catch (error) {
      return this.databaseFailure(error);
    }
  }

  async addRule(input: AddRuleInput): Promise<ActionResult> {
    const validation: string = this.validateRuleInput(input);
    if (validation.length > 0) {
      return MockService.failure(validation);
    }    const now: number = Date.now();
    const rule: AutomationRule = {
      id: `rule-${now}-${this.rules.length + 1}`,
      name: input.name.trim(),
      metric: input.metric,
      compareOperator: input.compareOperator,
      threshold: input.threshold,
      targetDeviceId: input.targetDeviceId,
      ruleAction: input.ruleAction,
      priority: this.nextRulePriority(),
      cooldownSeconds: input.cooldownSeconds,
      enabled: true,
      lastTriggeredAt: 0,
      triggerCount: 0,
      createdAt: now
    };
    try {
      await this.getRuleRepository().insert(rule);
      this.rules.push(rule);
      await this.appendLog(LogCategory.AUTOMATION, `${rule.name}已创建`, `规则 ${rule.id}`);
      this.rebuild();
      return MockService.success(`${rule.name}已创建`);
    } catch (error) {
      return this.databaseFailure(error);
    }
  }

  async updateRule(ruleId: string, input: AddRuleInput): Promise<ActionResult> {
    const index: number = this.findRuleIndex(ruleId);
    if (index < 0) {
      return MockService.failure('自动化规则不存在');
    }
    const validation: string = this.validateRuleInput(input, ruleId);
    if (validation.length > 0) {
      return MockService.failure(validation);
    }
    const rule: AutomationRule = this.rules[index];
    const updated: AutomationRule = {
      id: rule.id,
      name: input.name.trim(),
      metric: input.metric,
      compareOperator: input.compareOperator,
      threshold: input.threshold,
      targetDeviceId: input.targetDeviceId,
      ruleAction: input.ruleAction,
      priority: rule.priority,
      cooldownSeconds: input.cooldownSeconds,
      enabled: rule.enabled,
      lastTriggeredAt: 0,
      triggerCount: rule.triggerCount,
      createdAt: rule.createdAt
    };
    try {
      const changed: boolean = await this.getRuleRepository().update(updated);
      if (!changed) {
        return MockService.failure('自动化规则不存在或已被删除');
      }
      this.rules[index] = updated;
      await this.appendLog(LogCategory.AUTOMATION, `${updated.name}已更新`, `规则 ${updated.id}`);
      this.rebuild();
      return MockService.success(`${updated.name}已更新`);
    } catch (error) {
      return this.databaseFailure(error);
    }
  }

  async deleteRule(ruleId: string): Promise<ActionResult> {
    const index: number = this.findRuleIndex(ruleId);
    if (index < 0) {
      return MockService.failure('自动化规则不存在');
    }
    const rule: AutomationRule = this.rules[index];
    try {
      const deleted: boolean = await this.getRuleRepository().deleteById(ruleId);
      if (!deleted) {
        return MockService.failure('自动化规则不存在或已被删除');
      }
      this.rules.splice(index, 1);
      await this.appendLog(LogCategory.AUTOMATION, `${rule.name}已删除`, `规则 ${rule.id}`);
      this.rebuild();
      return MockService.success(`${rule.name}已删除`);
    } catch (error) {
      return this.databaseFailure(error);
    }
  }

  async resolveEvent(eventId: string): Promise<ActionResult> {
    const index: number = this.findEventIndex(eventId);
    if (index < 0) {
      return MockService.failure('事件不存在');
    }
    const event: DisasterEvent = this.events[index];
    if (event.status === EventStatus.RESOLVED) {
      return MockService.failure('该事件已经处理完毕');
    }
    const now: number = Date.now();
    if (event.type === EventType.RESOURCE_SHORTAGE) {
      return MockService.failure('资源短缺不能直接关闭，请先补充资源，系统会在达到安全阈值后自动关闭');
    }
    if (event.type === EventType.ENVIRONMENT_ANOMALY && !MockAnalytics.isEnvironmentOk(this.environment)) {
      return MockService.failure('环境指标尚未恢复，请先修复环境或等待自动调节');
    }
    if (HazardEngine.isHazard(event.type)) {
      return this.handleHazardEvent(index, event, now);
    }
    if (event.type === EventType.DEVICE_FAULT) {
      return this.handleDeviceFaultEvent(index, event, now);
    }
    const resolution: string = event.type === EventType.DRILL
      ? '应急演练结束，未改变基地实际状态'
      : '环境已恢复，人工确认关闭';
    const updated: DisasterEvent = MockService.resolvedEvent(event, now, resolution);
    try {
      const changed: boolean = await this.getEventRepository().update(updated);
      if (!changed) {
        return MockService.failure('事件不存在或已被删除');
      }
      this.events[index] = updated;
      await this.appendLog(LogCategory.EVENT, `${event.title}已处理`, resolution);
      this.rebuild();
      return MockService.success(`${event.title}已处理完成`);
    } catch (error) {
      return this.databaseFailure(error);
    }
  }

  private async handleHazardEvent(
    index: number,
    event: DisasterEvent,
    now: number
  ): Promise<ActionResult> {
    const recovery: HazardRecoveryResult = HazardEngine.recover(
      event,
      this.devices,
      this.environment,
      this.resources,
      now
    );
    if (!recovery.success) {
      return MockService.failure(recovery.message);
    }
    const updated: DisasterEvent = MockService.resolvedEvent(event, now, recovery.resolution);
    const store = this.database.getStore();
    try {
      store.beginTransaction();
    } catch (error) {
      return this.databaseFailure(error);
    }
    try {
      for (const device of recovery.devices) {
        const beforeIndex: number = this.findDeviceIndex(device.id);
        if (beforeIndex < 0) {
          throw new Error(`处置目标设备不存在：${device.id}`);
        }
        if (this.hasDeviceChanged(this.devices[beforeIndex], device)) {
          const changed: boolean = await this.getDeviceRepository().update(device);
          if (!changed) {
            throw new Error(`设备 ${device.id} 更新失败`);
          }
        }
      }
      if (this.hasEnvironmentChanged(this.environment, recovery.environment)) {
        await this.getEnvironmentHistoryRepository().append(recovery.environment);
      }
      if (this.hasResourcesChanged(this.resources, recovery.resources)) {
        await this.getResourceHistoryRepository().append(recovery.resources);
      }
      const eventChanged: boolean = await this.getEventRepository().update(updated);
      if (!eventChanged) {
        throw new Error(`事件 ${event.id} 更新失败`);
      }
      await this.persistDeviceHistoryChanges(
        this.devices,
        recovery.devices,
        `事件处置：${event.title}`,
        now
      );
      await this.getOperationLogRepository().append(
        LogCategory.EVENT,
        `应急处置完成：${event.title}`,
        recovery.resolution,
        now,
        LogSource.OPERATION
      );
      store.commit();
    } catch (error) {
      this.rollbackQuietly(store);
      return this.databaseFailure(error);
    }

    this.devices = recovery.devices;
    this.environment = recovery.environment;
    this.resources = recovery.resources;
    this.events[index] = updated;
    this.rebuild();
    return MockService.success(`${event.title}处置完成：${recovery.resolution}`);
  }

  private async handleDeviceFaultEvent(
    index: number,
    event: DisasterEvent,
    now: number
  ): Promise<ActionResult> {
    const deviceIndex: number = this.findDeviceIndex(event.affectedDeviceId);
    if (deviceIndex < 0) {
      return MockService.failure('受影响设备不存在，无法执行检修');
    }
    const before: Device = this.devices[deviceIndex];
    const repaired: Device = {
      id: before.id,
      name: before.name,
      type: before.type,
      enabled: false,
      powerDrawWatts: before.powerDrawWatts,
      powerOutputWatts: before.powerOutputWatts,
      health: Math.min(100, before.health + SimulationConstants.HAZARD_RECOVERY_HEALTH),
      status: DeviceStatus.IDLE,
      faultCode: '',
      runtimeSeconds: before.runtimeSeconds,
      lastUpdatedAt: now
    };
    const resolution: string = `设备已检修，健康度恢复至 ${Formatter.number(repaired.health, 1)}%`;
    const updated: DisasterEvent = MockService.resolvedEvent(event, now, resolution);
    const store = this.database.getStore();
    try {
      store.beginTransaction();
    } catch (error) {
      return this.databaseFailure(error);
    }
    try {
      const changed: boolean = await this.getDeviceRepository().update(repaired);
      if (!changed) {
        throw new Error(`设备 ${repaired.id} 更新失败`);
      }
      const eventChanged: boolean = await this.getEventRepository().update(updated);
      if (!eventChanged) {
        throw new Error(`事件 ${event.id} 更新失败`);
      }
      await this.getDeviceHistoryRepository().append(
        MockService.deviceHistoryRecord(repaired, `事件处置：${event.title}`, now)
      );
      await this.getOperationLogRepository().append(
        LogCategory.EVENT,
        `设备故障已处置：${repaired.name}`,
        resolution,
        now,
        LogSource.OPERATION
      );
      store.commit();
    } catch (error) {
      this.rollbackQuietly(store);
      return this.databaseFailure(error);
    }
    this.devices[deviceIndex] = repaired;
    this.events[index] = updated;
    this.rebuild();
    return MockService.success(`${event.title}已处置，${resolution}`);
  }

  async createDrillEvent(): Promise<ActionResult> {
    if (!this.initialized) {
      return MockService.failure('本地数据尚未初始化');
    }
    if (this.tickInProgress) {
      return MockService.failure('仿真周期正在执行，请稍候再发起演练');
    }
    for (const event of this.events) {
      if (event.type === EventType.DRILL && event.status === EventStatus.ACTIVE) {
        return MockService.failure('已有进行中的应急演练，请先结束当前演练');
      }
    }
    const now: number = Date.now();
    const event: DisasterEvent = {
      id: `evt-drill-${now}`,
      type: EventType.DRILL,
      title: '基地应急演练',
      description: '模拟外部冲击，检验设备联动与人员响应流程。',
      severity: EventSeverity.INFO,
      status: EventStatus.ACTIVE,
      startedAt: now,
      resolvedAt: 0,
      affectedDeviceId: 'defense-01',
      resolution: ''
    };
    try {
      await this.getEventRepository().insert(event);
      this.events.unshift(event);
      await this.appendLog(LogCategory.EVENT, '应急演练已发起', `事件 ${event.id}`);
      this.rebuild();
      return MockService.success('应急演练已发起');
    } catch (error) {
      return this.databaseFailure(error);
    }
  }

  async restock(metric: MetricKey, amount: number): Promise<ActionResult> {
    let capacity: number = 0;
    switch (metric) {
      case MetricKey.POWER:
        capacity = this.resources.powerCapacity;
        break;
      case MetricKey.WATER:
        capacity = this.resources.waterCapacity;
        break;
      case MetricKey.FOOD:
        capacity = this.resources.foodCapacity;
        break;
      case MetricKey.FUEL:
        capacity = this.resources.fuelCapacity;
        break;
      default:
        return MockService.failure('该资源暂不支持补给');
    }
    const check = Validator.range(amount, 0.1, capacity, '补给量');
    if (!check.valid) {
      return MockService.failure(check.message);
    }
    const updated: ResourceState = {
      power: metric === MetricKey.POWER
        ? Math.min(capacity, this.resources.power + amount) : this.resources.power,
      powerCapacity: this.resources.powerCapacity,
      water: metric === MetricKey.WATER
        ? Math.min(capacity, this.resources.water + amount) : this.resources.water,
      waterCapacity: this.resources.waterCapacity,
      food: metric === MetricKey.FOOD
        ? Math.min(capacity, this.resources.food + amount) : this.resources.food,
      foodCapacity: this.resources.foodCapacity,
      fuel: metric === MetricKey.FUEL
        ? Math.min(capacity, this.resources.fuel + amount) : this.resources.fuel,
      fuelCapacity: this.resources.fuelCapacity,
      updatedAt: Date.now()
    };
    try {
      await this.getResourceHistoryRepository().append(updated);
      this.resources = updated;
      await this.appendLog(LogCategory.RESOURCE, '资源补给完成', `补给量 ${amount}`);
      this.rebuild();
      return MockService.success('资源补给完成');
    } catch (error) {
      return this.databaseFailure(error);
    }
  }

  async restockAll(): Promise<ActionResult> {
    const updated: ResourceState = {
      power: this.resources.powerCapacity,
      powerCapacity: this.resources.powerCapacity,
      water: this.resources.waterCapacity,
      waterCapacity: this.resources.waterCapacity,
      food: this.resources.foodCapacity,
      foodCapacity: this.resources.foodCapacity,
      fuel: this.resources.fuelCapacity,
      fuelCapacity: this.resources.fuelCapacity,
      updatedAt: Date.now()
    };
    try {
      await this.getResourceHistoryRepository().append(updated);
      this.resources = updated;
      await this.appendLog(LogCategory.RESOURCE, '全部资源已补满', '一键补给');
      this.rebuild();
      return MockService.success('全部资源已补满');
    } catch (error) {
      return this.databaseFailure(error);
    }
  }

  async applyEnvironmentPreset(preset: EnvironmentPreset): Promise<ActionResult> {
    let temperature: number = this.environment.temperature;
    let humidity: number = this.environment.humidity;
    let oxygen: number = this.environment.oxygen;
    let co2: number = this.environment.co2;
    let soilMoisture: number = this.environment.soilMoisture;
    let label: string = '';
    switch (preset) {
      case EnvironmentPreset.NORMAL:
        temperature = 22.6;
        humidity = 47;
        oxygen = 20.7;
        co2 = 430;
        soilMoisture = 58;
        label = '标准环境';
        break;
      case EnvironmentPreset.HEAT:
        temperature = 34.5;
        humidity = 38;
        oxygen = 20.4;
        co2 = 620;
        soilMoisture = 42;
        label = '高温环境';
        break;
      case EnvironmentPreset.LOW_OXYGEN:
        temperature = 21.8;
        humidity = 44;
        oxygen = 17.8;
        co2 = 900;
        soilMoisture = 50;
        label = '低氧环境';
        break;
      case EnvironmentPreset.HUMID:
        temperature = 24.2;
        humidity = 82;
        oxygen = 20.5;
        co2 = 560;
        soilMoisture = 78;
        label = '高湿环境';
        break;
      default:
        return MockService.failure('未知的环境预设');
    }
    const updated: EnvironmentState = {
      temperature: temperature,
      humidity: humidity,
      oxygen: oxygen,
      co2: co2,
      soilMoisture: soilMoisture,
      updatedAt: Date.now()
    };
    try {
      await this.getEnvironmentHistoryRepository().append(updated);
      this.environment = updated;
      await this.appendLog(LogCategory.ENVIRONMENT, `已切换到${label}`, '环境预设');
      this.rebuild();
      return MockService.success(`已切换到${label}`);
    } catch (error) {
      return this.databaseFailure(error);
    }
  }

  async saveBaseConfig(config: BaseConfig): Promise<ActionResult> {
    const nameCheck = Validator.baseName(config.baseName);
    if (!nameCheck.valid) {
      return MockService.failure(nameCheck.message);
    }
    const speedCheck = Validator.simulationSpeed(config.simulationSpeed);
    if (!speedCheck.valid) {
      return MockService.failure(speedCheck.message);
    }
    const updated: BaseConfig = {
      baseName: config.baseName.trim(),
      runMode: config.runMode,
      simulationSpeed: config.simulationSpeed,
      automationEnabled: config.automationEnabled,
      notificationsEnabled: config.notificationsEnabled
    };
    try {
      await this.getSettingsRepository().save(updated);
      this.baseConfig = updated;
      await this.appendLog(LogCategory.SETTINGS, '基地设置已保存', updated.baseName);
      this.rebuild();
      return MockService.success('基地设置已保存');
    } catch (error) {
      return this.databaseFailure(error);
    }
  }

  async setAutomationEnabled(enabled: boolean): Promise<ActionResult> {
    const updated: BaseConfig = {
      baseName: this.baseConfig.baseName,
      runMode: this.baseConfig.runMode,
      simulationSpeed: this.baseConfig.simulationSpeed,
      automationEnabled: enabled,
      notificationsEnabled: this.baseConfig.notificationsEnabled
    };
    try {
      await this.getSettingsRepository().save(updated);
      this.baseConfig = updated;
      await this.appendLog(LogCategory.SETTINGS, `自动化联动已${enabled ? '开启' : '关闭'}`, '');
      this.rebuild();
      return MockService.success(`自动化联动已${enabled ? '开启' : '关闭'}`);
    } catch (error) {
      return this.databaseFailure(error);
    }
  }

  async setNotificationsEnabled(enabled: boolean): Promise<ActionResult> {
    const updated: BaseConfig = {
      baseName: this.baseConfig.baseName,
      runMode: this.baseConfig.runMode,
      simulationSpeed: this.baseConfig.simulationSpeed,
      automationEnabled: this.baseConfig.automationEnabled,
      notificationsEnabled: enabled
    };
    try {
      await this.getSettingsRepository().save(updated);
      this.baseConfig = updated;
      await this.appendLog(LogCategory.SETTINGS, `异常通知已${enabled ? '开启' : '关闭'}`, '');
      this.rebuild();
      return MockService.success(`异常通知已${enabled ? '开启' : '关闭'}`);
    } catch (error) {
      return this.databaseFailure(error);
    }
  }

  async reset(): Promise<ActionResult> {
    if (this.tickInProgress) {
      return MockService.failure('仿真周期正在执行，请稍候再重置');
    }
    const bundle: MockDataBundle = createMockDataBundle();
    const store = this.database.getStore();
    try {
      store.beginTransaction();
    } catch (error) {
      return this.databaseFailure(error);
    }
    try {
      await this.getDeviceRepository().deleteAll();
      await this.getRuleRepository().deleteAll();
      await this.getEventRepository().deleteAll();
      await this.getEnvironmentHistoryRepository().deleteAll();
      await this.getResourceHistoryRepository().deleteAll();
      await this.getOperationLogRepository().deleteAll();
      await this.getEnergyRecordRepository().deleteAll();
      await this.getDeviceHistoryRepository().deleteAll();
      await this.insertSeedData(bundle, Date.now());
      await this.getMetaRepository().set(DatabaseSchema.META_SIM_TICK_KEY, '0');
      await this.getMetaRepository().set(DatabaseSchema.META_SIM_HOURS_KEY, '0');
      await this.getOperationLogRepository().append(
        LogCategory.SYSTEM,
        '基地数据已重置',
        '用户主动恢复初始数据'
      );
      store.commit();
    } catch (error) {
      this.rollbackQuietly(store);
      return this.databaseFailure(error);
    }

    try {
      await this.getSettingsRepository().save(bundle.baseConfig);
    } catch (error) {
      Logger.warn(TAG, '重置后设置保存失败，继续使用已恢复的数据库数据');
    }
    this.devices = bundle.devices;
    this.environment = bundle.environment;
    this.resources = bundle.resources;
    this.rules = bundle.rules;
    this.events = bundle.events;
    this.baseConfig = bundle.baseConfig;
    this.latestEnergy = null;
    this.resourceFlow = MockService.emptyFlow();
    this.simulationStatus = {
      running: this.simulationStatus.running,
      tickCount: 0,
      simulatedHours: 0,
      lastTickAt: 0,
      lastDurationMs: 0,
      lastError: ''
    };
    try {
      await this.ensureDeviceHistoryBaseline();
    } catch (error) {
      Logger.warn(TAG, '重置后设备历史基线写入失败');
    }
    this.rebuild();
    return MockService.success('基地数据已恢复为初始状态');
  }

  private async doInitialize(context: common.Context): Promise<void> {
    await this.database.initialize(context);
    this.settingsRepository = new SettingsRepository();
    await this.settingsRepository.initialize(context);
    const store = this.database.getStore();
    this.deviceRepository = new DeviceRepository(store);
    this.ruleRepository = new AutomationRuleRepository(store);
    this.eventRepository = new EventRepository(store);
    this.environmentHistoryRepository = new EnvironmentHistoryRepository(store);
    this.resourceHistoryRepository = new ResourceHistoryRepository(store);
    this.operationLogRepository = new OperationLogRepository(store);
    this.metaRepository = new MetaRepository(store);
    this.energyRecordRepository = new EnergyRecordRepository(store);
    this.deviceHistoryRepository = new DeviceHistoryRepository(store);
    await this.seedIfNeeded();
    await this.loadState();
    await this.ensureDeviceHistoryBaseline();
    this.initialized = true;
    this.rebuild();
    await this.appendLog(
      LogCategory.DATABASE,
      '本地数据已就绪',
      `设备 ${this.devices.length} 台，规则 ${this.rules.length} 条，事件 ${this.events.length} 起`
    );
    Logger.info(TAG, '数据库与设置初始化完成');
  }

  private async seedIfNeeded(): Promise<void> {
    const flag: string | null = await this.getMetaRepository().get(DatabaseSchema.META_SEED_KEY);
    if (flag === '1') {
      await this.ensureCurrentHistories();
      await this.ensureSettings();
      return;
    }

    const deviceCount: number = await this.getDeviceRepository().count();
    const ruleCount: number = await this.getRuleRepository().count();
    const eventCount: number = await this.getEventRepository().count();
    const existingCount: number = deviceCount + ruleCount + eventCount;
    if (existingCount > 0) {
      await this.getMetaRepository().set(DatabaseSchema.META_SEED_KEY, '1');
      await this.ensureCurrentHistories();
      await this.ensureSettings();
      await this.getOperationLogRepository().append(
        LogCategory.SYSTEM,
        '检测到已有数据，已跳过默认初始化',
        `设备 ${deviceCount} 台，规则 ${ruleCount} 条，事件 ${eventCount} 起`
      );
      Logger.info(TAG, '检测到已有数据，跳过默认初始化');
      return;
    }

    await this.seedDefaults();
  }

  private async seedDefaults(): Promise<void> {
    const bundle: MockDataBundle = createMockDataBundle();
    if (!this.getSettingsRepository().hasValues()) {
      await this.getSettingsRepository().save(bundle.baseConfig);
    }
    const store = this.database.getStore();
    try {
      store.beginTransaction();
    } catch (error) {
      throw toError(error);
    }
    try {
      await this.insertSeedData(bundle, Date.now());
      store.commit();
    } catch (error) {
      this.rollbackQuietly(store);
      throw toError(error);
    }
    Logger.info(TAG, '首次启动默认数据初始化完成');
  }

  private async insertSeedData(bundle: MockDataBundle, now: number): Promise<void> {
    for (const device of bundle.devices) {
      await this.getDeviceRepository().insert(device);
    }
    for (const rule of bundle.rules) {
      await this.getRuleRepository().insert(rule);
    }
    for (const event of bundle.events) {
      await this.getEventRepository().insert(event);
    }
    await this.getEnvironmentHistoryRepository().append(bundle.environment);
    await this.getResourceHistoryRepository().append(bundle.resources);
    await this.getOperationLogRepository().append(
      LogCategory.SYSTEM,
      '基地数据初始化完成',
      `设备 ${bundle.devices.length} 台，规则 ${bundle.rules.length} 条，事件 ${bundle.events.length} 起`,
      now
    );
    await this.getMetaRepository().set(DatabaseSchema.META_SEED_KEY, '1');
  }

  private async ensureCurrentHistories(): Promise<void> {
    const bundle: MockDataBundle = createMockDataBundle();
    if (await this.getEnvironmentHistoryRepository().findLatest() === null) {
      await this.getEnvironmentHistoryRepository().append(bundle.environment);
    }
    if (await this.getResourceHistoryRepository().findLatest() === null) {
      await this.getResourceHistoryRepository().append(bundle.resources);
    }
  }

  private async ensureSettings(): Promise<void> {
    if (!this.getSettingsRepository().hasValues()) {
      await this.getSettingsRepository().save(createMockBaseConfig());
    }
  }

  private async ensureDeviceHistoryBaseline(): Promise<void> {
    if (await this.getDeviceHistoryRepository().count() > 0) {
      return;
    }
    const now: number = Date.now();
    for (const device of this.devices) {
      await this.getDeviceHistoryRepository().append(
        MockService.deviceHistoryRecord(device, '初始化基线', now)
      );
    }
  }

  private async loadState(): Promise<void> {
    this.devices = await this.getDeviceRepository().findAll();
    this.rules = await this.getRuleRepository().findAll();
    this.events = await this.getEventRepository().findAll();
    const environmentRecord: EnvironmentHistoryRecord | null =
      await this.getEnvironmentHistoryRepository().findLatest();
    if (environmentRecord === null) {
      this.environment = createMockDataBundle().environment;
    } else {
      this.environment = {
        temperature: environmentRecord.temperature,
        humidity: environmentRecord.humidity,
        oxygen: environmentRecord.oxygen,
        co2: environmentRecord.co2,
        soilMoisture: environmentRecord.soilMoisture,
        updatedAt: environmentRecord.recordedAt
      };
    }
    const resourceRecord: ResourceHistoryRecord | null =
      await this.getResourceHistoryRepository().findLatest();
    if (resourceRecord === null) {
      this.resources = createMockDataBundle().resources;
    } else {
      this.resources = {
        power: resourceRecord.power,
        powerCapacity: AppLimits.POWER_MAX,
        water: resourceRecord.water,
        waterCapacity: AppLimits.WATER_MAX,
        food: resourceRecord.food,
        foodCapacity: AppLimits.FOOD_MAX,
        fuel: resourceRecord.fuel,
        fuelCapacity: AppLimits.FUEL_MAX,
        updatedAt: resourceRecord.recordedAt
      };
    }
    this.baseConfig = this.getSettingsRepository().load();
    this.latestEnergy = await this.getEnergyRecordRepository().findLatest();
    const tickValue: string | null =
      await this.getMetaRepository().get(DatabaseSchema.META_SIM_TICK_KEY);
    const hoursValue: string | null =
      await this.getMetaRepository().get(DatabaseSchema.META_SIM_HOURS_KEY);
    const tickCount: number = MockService.parseMetaNumber(tickValue);
    const simulatedHours: number = MockService.parseMetaNumber(hoursValue);
    this.simulationStatus = {
      running: this.simulationStatus.running,
      tickCount: tickCount,
      simulatedHours: simulatedHours,
      lastTickAt: this.latestEnergy === null ? 0 : this.latestEnergy.recordedAt,
      lastDurationMs: 0,
      lastError: ''
    };
    this.resourceFlow = MockService.emptyFlow();
  }

  private async persistSimulation(
    result: SimulationTickResult,
    tickCount: number,
    totalHours: number,
    previousDevices: Device[]
  ): Promise<void> {
    const store = this.database.getStore();
    try {
      store.beginTransaction();
    } catch (error) {
      throw toError(error);
    }
    try {
      for (const device of result.devices) {
        const changed: boolean = await this.getDeviceRepository().update(device);
        if (!changed) {
          throw new Error(`设备 ${device.id} 更新失败`);
        }
      }
      for (const rule of result.rules) {
        const changed: boolean = await this.getRuleRepository().update(rule);
        if (!changed) {
          throw new Error(`规则 ${rule.id} 更新失败`);
        }
      }
      for (const event of result.newEvents) {
        await this.getEventRepository().insert(event);
      }
      for (const event of result.updatedEvents) {
        const changed: boolean = await this.getEventRepository().update(event);
        if (!changed) {
          throw new Error(`事件 ${event.id} 更新失败`);
        }
      }
      await this.getEnvironmentHistoryRepository().append(result.environment);
      await this.getResourceHistoryRepository().append(result.resources);
      const energyId: number = await this.getEnergyRecordRepository().append(result.energy);
      result.energy.id = energyId;
      for (const log of result.logs) {
        await this.getOperationLogRepository().append(
          log.category,
          log.message,
          log.detail,
          result.energy.recordedAt,
          LogSource.SIMULATION
        );
      }
      await this.persistDeviceHistoryChanges(
        previousDevices,
        result.devices,
        '仿真周期状态变化',
        result.energy.recordedAt
      );
      await this.getMetaRepository().set(
        DatabaseSchema.META_SIM_TICK_KEY,
        `${tickCount}`
      );
      await this.getMetaRepository().set(
        DatabaseSchema.META_SIM_HOURS_KEY,
        `${Formatter.number(totalHours, 3)}`
      );
      store.commit();
    } catch (error) {
      this.rollbackQuietly(store);
      throw toError(error);
    }
  }

  private applySimulationResult(
    result: SimulationTickResult,
    tickCount: number,
    totalHours: number,
    startedAt: number
  ): void {
    this.devices = result.devices;
    this.environment = result.environment;
    this.resources = result.resources;
    this.rules = result.rules;
    this.events = result.events;
    this.latestEnergy = result.energy;
    this.resourceFlow = result.flow;
    this.simulationStatus = {
      running: this.simulationStatus.running,
      tickCount: tickCount,
      simulatedHours: totalHours,
      lastTickAt: result.energy.recordedAt,
      lastDurationMs: Date.now() - startedAt,
      lastError: ''
    };
    this.rebuild();
  }

  private rollbackQuietly(store: relationalStore.RdbStore): void {
    try {
      store.rollBack();
    } catch (error) {
      Logger.warn(TAG, '数据库回滚失败');
    }
  }

  private async appendLog(category: LogCategory, message: string, detail: string): Promise<void> {
    try {
      await this.getOperationLogRepository().append(category, message, detail);
    } catch (error) {
      Logger.warn(TAG, `操作日志写入失败：${message}`);
    }
  }

  private rebuild(): void {
    const statuses: ResourceStatus[] =
      MockAnalytics.buildResourceStatuses(this.resources, this.resourceFlow);
    const survival: SurvivalAssessment = MockAnalytics.computeSurvival(
      this.devices,
      this.resources,
      this.environment,
      this.events,
      statuses
    );
    const summary: DashboardSummary = MockAnalytics.computeSummary(
      this.devices,
      this.resources,
      this.environment,
      this.events,
      statuses,
      survival
    );
    const diagnoses: DiagnosisItem[] = DiagnosticsEngine.diagnose(
      this.devices,
      this.environment,
      this.rules,
      this.events,
      statuses
    );
    const statistics: StatisticsSummary = MockAnalytics.computeStatistics(
      this.devices,
      this.environment,
      this.rules,
      this.events,
      statuses
    );
    this.snapshot = {
      devices: this.devices,
      environment: this.environment,
      resources: this.resources,
      rules: this.rules,
      events: this.events,
      baseConfig: this.baseConfig,
      resourceStatuses: statuses,
      resourceFlow: this.resourceFlow,
      latestEnergy: this.latestEnergy,
      simulation: this.simulationStatus,
      summary: summary,
      survival: survival,
      diagnoses: diagnoses,
      statistics: statistics,
      trend: MockAnalytics.buildTrend(summary, statuses),
      updatedAt: Date.now()
    };
    const listeners: MockListener[] = this.listeners.slice();
    for (const listener of listeners) {
      try {
        listener(this.snapshot);
      } catch (error) {
        Logger.warn(TAG, '状态监听器执行失败，已隔离');
      }
    }
  }

  private nextRulePriority(): number {
    let max: number = 0;
    for (const rule of this.rules) {
      if (rule.priority > max) {
        max = rule.priority;
      }
    }
    return max + 1;
  }

  private findDeviceIndex(deviceId: string): number {
    for (let i = 0; i < this.devices.length; i++) {
      if (this.devices[i].id === deviceId) {
        return i;
      }
    }
    return -1;
  }

  private validateRuleInput(input: AddRuleInput, excludeRuleId: string = ''): string {
    const nameCheck = Validator.requiredText(input.name, '规则名称', 2, 30);
    if (!nameCheck.valid) {
      return nameCheck.message;
    }
    if (input.metric === MetricKey.UNKNOWN) {
      return '请选择监测指标';
    }
    if (input.compareOperator === ComparisonOperator.UNKNOWN) {
      return '请选择比较条件';
    }
    if (input.ruleAction === RuleAction.UNKNOWN) {
      return '请选择执行动作';
    }
    const thresholdCheck = Validator.ruleThreshold(input.metric, input.threshold);
    if (!thresholdCheck.valid) {
      return thresholdCheck.message;
    }
    const cooldownCheck = Validator.range(input.cooldownSeconds, 10, 3600, '冷却时间');
    if (!cooldownCheck.valid) {
      return cooldownCheck.message;
    }
    if (this.findDeviceIndex(input.targetDeviceId) < 0) {
      return '目标设备不存在';
    }
    if (this.hasDuplicateRule(input, excludeRuleId)) {
      return '已存在同名或相同触发条件的自动化规则';
    }
    return '';
  }

  private hasDuplicateRule(input: AddRuleInput, excludeRuleId: string): boolean {
    const name: string = input.name.trim();
    for (const rule of this.rules) {
      if (rule.id === excludeRuleId) {
        continue;
      }
      if (rule.name === name) {
        return true;
      }
      if (
        rule.metric === input.metric &&
        rule.compareOperator === input.compareOperator &&
        Math.abs(rule.threshold - input.threshold) < 0.0001 &&
        rule.targetDeviceId === input.targetDeviceId &&
        rule.ruleAction === input.ruleAction
      ) {
        return true;
      }
    }
    return false;
  }

  private enableBlockReason(device: Device): string {
    if (
      device.type === DeviceType.GENERATOR &&
      this.resources.fuel <= SimulationConstants.GENERATOR_FUEL_MIN
    ) {
      return '燃料不足，无法启动发电机';
    }
    if (
      device.type !== DeviceType.GENERATOR &&
      this.resources.power <= SimulationConstants.POWER_RESTORE_THRESHOLD
    ) {
      return '电力不足，请先恢复供电';
    }
    if (device.type === DeviceType.HYDROPONICS && this.resources.water <= 1) {
      return '水源不足，请先补充水源';
    }
    return '';
  }

  private statusForEnabled(type: DeviceType): DeviceStatus {
    if (type === DeviceType.GENERATOR) {
      return this.resources.fuel > SimulationConstants.GENERATOR_FUEL_MIN
        ? DeviceStatus.RUNNING : DeviceStatus.IDLE;
    }
    return this.resources.power > SimulationConstants.POWER_RESTORE_THRESHOLD
      ? DeviceStatus.RUNNING : DeviceStatus.OFFLINE;
  }

  private findRuleIndex(ruleId: string): number {
    for (let i = 0; i < this.rules.length; i++) {
      if (this.rules[i].id === ruleId) {
        return i;
      }
    }
    return -1;
  }

  private findEventIndex(eventId: string): number {
    for (let i = 0; i < this.events.length; i++) {
      if (this.events[i].id === eventId) {
        return i;
      }
    }
    return -1;
  }

  private databaseFailure(error: Object): ActionResult {
    const normalized: Error = toError(error);
    Logger.error(TAG, `数据库操作失败：${normalized.message}`);
    return MockService.failure('本地数据库操作失败，请稍后重试');
  }

  private getDeviceRepository(): DeviceRepository {
    if (this.deviceRepository === null) {
      throw new Error('设备仓储尚未初始化');
    }
    return this.deviceRepository;
  }

  private getRuleRepository(): AutomationRuleRepository {
    if (this.ruleRepository === null) {
      throw new Error('规则仓储尚未初始化');
    }
    return this.ruleRepository;
  }

  private getEventRepository(): EventRepository {
    if (this.eventRepository === null) {
      throw new Error('事件仓储尚未初始化');
    }
    return this.eventRepository;
  }

  private getEnvironmentHistoryRepository(): EnvironmentHistoryRepository {
    if (this.environmentHistoryRepository === null) {
      throw new Error('环境历史仓储尚未初始化');
    }
    return this.environmentHistoryRepository;
  }

  private getResourceHistoryRepository(): ResourceHistoryRepository {
    if (this.resourceHistoryRepository === null) {
      throw new Error('资源历史仓储尚未初始化');
    }
    return this.resourceHistoryRepository;
  }

  private getEnergyRecordRepository(): EnergyRecordRepository {
    if (this.energyRecordRepository === null) {
      throw new Error('能耗记录仓储尚未初始化');
    }
    return this.energyRecordRepository;
  }

  private getOperationLogRepository(): OperationLogRepository {
    if (this.operationLogRepository === null) {
      throw new Error('操作日志仓储尚未初始化');
    }
    return this.operationLogRepository;
  }

  private getMetaRepository(): MetaRepository {
    if (this.metaRepository === null) {
      throw new Error('元数据仓储尚未初始化');
    }
    return this.metaRepository;
  }

  private getSettingsRepository(): SettingsRepository {
    if (this.settingsRepository === null) {
      throw new Error('设置仓储尚未初始化');
    }
    return this.settingsRepository;
  }

  private getDeviceHistoryRepository(): DeviceHistoryRepository {
    if (this.deviceHistoryRepository === null) {
      throw new Error('设备历史仓储尚未初始化');
    }
    return this.deviceHistoryRepository;
  }

  private hasDeviceChanged(before: Device, after: Device): boolean {
    return before.status !== after.status ||
      before.enabled !== after.enabled ||
      before.faultCode !== after.faultCode ||
      Math.abs(before.health - after.health) >= 2;
  }

  private hasEnvironmentChanged(before: EnvironmentState, after: EnvironmentState): boolean {
    return Math.abs(before.temperature - after.temperature) > 0.0001 ||
      Math.abs(before.humidity - after.humidity) > 0.0001 ||
      Math.abs(before.oxygen - after.oxygen) > 0.0001 ||
      Math.abs(before.co2 - after.co2) > 0.0001 ||
      Math.abs(before.soilMoisture - after.soilMoisture) > 0.0001;
  }

  private hasResourcesChanged(before: ResourceState, after: ResourceState): boolean {
    return Math.abs(before.power - after.power) > 0.0001 ||
      Math.abs(before.water - after.water) > 0.0001 ||
      Math.abs(before.food - after.food) > 0.0001 ||
      Math.abs(before.fuel - after.fuel) > 0.0001;
  }

  private async persistDeviceHistoryChanges(
    beforeDevices: Device[],
    afterDevices: Device[],
    reason: string,
    recordedAt: number
  ): Promise<void> {
    for (const after of afterDevices) {
      let before: Device | null = null;
      for (const candidate of beforeDevices) {
        if (candidate.id === after.id) {
          before = candidate;
          break;
        }
      }
      if (before !== null && this.hasDeviceChanged(before, after)) {
        await this.getDeviceHistoryRepository().append(
          MockService.deviceHistoryRecord(after, reason, recordedAt)
        );
      }
    }
  }

  private async appendDeviceHistorySafe(device: Device, reason: string): Promise<void> {
    try {
      await this.getDeviceHistoryRepository().append(
        MockService.deviceHistoryRecord(device, reason, Date.now())
      );
    } catch (error) {
      Logger.warn(TAG, `设备历史写入失败：${device.id}`);
    }
  }

  private static deviceHistoryRecord(
    device: Device,
    reason: string,
    recordedAt: number
  ): DeviceHistoryRecord {
    return {
      id: 0,
      deviceId: device.id,
      deviceName: device.name,
      status: device.status,
      enabled: device.enabled,
      health: device.health,
      faultCode: device.faultCode,
      runtimeSeconds: device.runtimeSeconds,
      reason: reason,
      recordedAt: recordedAt
    };
  }

  private static resolvedEvent(
    event: DisasterEvent,
    resolvedAt: number,
    resolution: string
  ): DisasterEvent {
    return {
      id: event.id,
      type: event.type,
      title: event.title,
      description: event.description,
      severity: event.severity,
      status: EventStatus.RESOLVED,
      startedAt: event.startedAt,
      resolvedAt: resolvedAt,
      affectedDeviceId: event.affectedDeviceId,
      resolution: resolution
    };
  }

  private static emptyEnvironment(): EnvironmentState {
    return {
      temperature: 0,
      humidity: 0,
      oxygen: 0,
      co2: 0,
      soilMoisture: 0,
      updatedAt: 0
    };
  }

  private static emptyResources(): ResourceState {
    return {
      power: 0,
      powerCapacity: AppLimits.POWER_MAX,
      water: 0,
      waterCapacity: AppLimits.WATER_MAX,
      food: 0,
      foodCapacity: AppLimits.FOOD_MAX,
      fuel: 0,
      fuelCapacity: AppLimits.FUEL_MAX,
      updatedAt: 0
    };
  }

  private static emptyFlow(): ResourceFlow {
    return {
      powerProduced: 0,
      powerConsumed: 0,
      waterProduced: 0,
      waterConsumed: 0,
      foodProduced: 0,
      foodConsumed: 0,
      fuelConsumed: 0
    };
  }

  private static emptySimulationStatus(): SimulationStatus {
    return {
      running: false,
      tickCount: 0,
      simulatedHours: 0,
      lastTickAt: 0,
      lastDurationMs: 0,
      lastError: ''
    };
  }

  private static parseMetaNumber(value: string | null): number {
    if (value === null) {
      return 0;
    }
    const parsed: number = Number(value);
    if (!Number.isFinite(parsed) || parsed < 0) {
      return 0;
    }
    return parsed;
  }

  private static emptySnapshot(): MockSnapshot {
    const survival: SurvivalAssessment = {
      index: 0,
      level: SurvivalLevel.UNKNOWN,
      levelLabel: '数据加载中',
      riskLevel: RiskLevel.UNKNOWN,
      riskLabel: '数据加载中',
      riskReasons: [],
      resourceScore: 0,
      environmentScore: 0,
      deviceScore: 0,
      protectionScore: 0,
      baseScore: 0,
      eventPenalty: 0,
      degradationCap: 100,
      degradationReasons: []
    };
    const summary: DashboardSummary = {
      survivalIndex: 0,
      level: SurvivalLevel.UNKNOWN,
      levelLabel: '数据加载中',
      riskLevel: RiskLevel.UNKNOWN,
      riskLabel: '数据加载中',
      riskReasons: [],
      runningDevices: 0,
      totalDevices: 0,
      faultDevices: 0,
      activeEvents: 0,
      netPowerKw: 0,
      environmentOk: false,
      alerts: []
    };
    const statistics: StatisticsSummary = {
      totalDevices: 0,
      runningDevices: 0,
      idleDevices: 0,
      faultDevices: 0,
      averageHealth: 0,
      runningRatio: 0,
      idleRatio: 0,
      faultRatio: 0,
      totalRules: 0,
      activeRules: 0,
      activeEvents: 0,
      resolvedEvents: 0,
      averageResourceRatio: 0,
      environmentScore: 0
    };
    return {
      devices: [],
      environment: MockService.emptyEnvironment(),
      resources: MockService.emptyResources(),
      rules: [],
      events: [],
      baseConfig: createMockBaseConfig(),
      resourceStatuses: [],
      resourceFlow: MockService.emptyFlow(),
      latestEnergy: null,
      simulation: MockService.emptySimulationStatus(),
      summary: summary,
      survival: survival,
      diagnoses: [],
      statistics: statistics,
      trend: [],
      updatedAt: 0
    };
  }

  private static success(message: string): ActionResult {
    return { success: true, message: message };
  }

  private static failure(message: string): ActionResult {
    return { success: false, message: message };
  }
}
