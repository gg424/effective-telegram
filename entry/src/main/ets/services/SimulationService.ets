import { SimulationConstants } from '../common/constants/SimulationConstants';
import { ActionResult } from '../models/MockSnapshot';
import { toError } from '../utils/ErrorUtils';
import { Logger } from '../utils/Logger';
import { MockService } from './MockService';

const TAG: string = 'SimulationService';

export class SimulationService {
  private static instance: SimulationService | null = null;
  private mockService: MockService = MockService.getInstance();
  private timerId: number = -1;
  private ticking: boolean = false;

  static getInstance(): SimulationService {
    if (SimulationService.instance === null) {
      SimulationService.instance = new SimulationService();
    }
    return SimulationService.instance;
  }

  isRunning(): boolean {
    return this.timerId >= 0;
  }

  start(): void {
    if (this.timerId >= 0) {
      return;
    }
    this.mockService.setSimulationRunning(true);
    this.timerId = setInterval(() => {
      this.onTimer();
    }, SimulationConstants.TICK_INTERVAL_MS);
    if (this.mockService.isInitialized()) {
      this.tickNow();
    }
    Logger.info(TAG, '统一仿真调度已启动');
  }

  stop(): void {
    if (this.timerId >= 0) {
      clearInterval(this.timerId);
      this.timerId = -1;
    }
    this.mockService.setSimulationRunning(false);
    Logger.info(TAG, '统一仿真调度已暂停');
  }

  tickNow(): Promise<ActionResult> {
    if (this.ticking) {
      return Promise.resolve(SimulationService.failure('仿真周期正在执行，请稍候'));
    }
    if (!this.mockService.isInitialized()) {
      return Promise.resolve(SimulationService.failure('本地数据尚未初始化'));
    }
    this.ticking = true;
    return this.mockService.runSimulationTick().then((result: ActionResult) => {
      this.ticking = false;
      return result;
    }).catch((error: Object) => {
      this.ticking = false;
      const normalized = toError(error);
      Logger.error(TAG, `仿真周期异常：${normalized.message}`);
      return SimulationService.failure('仿真周期执行失败，请稍后重试');
    });
  }

  private onTimer(): void {
    if (!this.mockService.isInitialized()) {
      return;
    }
    this.tickNow();
  }

  private static failure(message: string): ActionResult {
    return {
      success: false,
      message: message
    };
  }
}
