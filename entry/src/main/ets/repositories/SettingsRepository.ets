import { common } from '@kit.AbilityKit';
import { preferences } from '@kit.ArkData';
import { createMockBaseConfig } from '../mock/MockData';
import { BaseConfig } from '../models/BaseConfig';
import { RunMode } from '../models/Enums';
import { parseRunMode } from '../models/EnumCodec';
import { Validator } from '../utils/Validation';

const PREFERENCES_NAME: string = 'ark_settings';
const KEY_BASE_NAME: string = 'baseName';
const KEY_RUN_MODE: string = 'runMode';
const KEY_SIMULATION_SPEED: string = 'simulationSpeed';
const KEY_AUTOMATION_ENABLED: string = 'automationEnabled';
const KEY_NOTIFICATIONS_ENABLED: string = 'notificationsEnabled';
const KEY_SETTINGS_VERSION: string = 'settingsVersion';
const SETTINGS_VERSION: number = 1;

export class SettingsRepository {
  private store: preferences.Preferences | null = null;
  private initPromise: Promise<void> | null = null;

  initialize(context: common.Context): Promise<void> {
    if (this.store !== null) {
      return Promise.resolve();
    }
    if (this.initPromise !== null) {
      return this.initPromise;
    }
    const options: preferences.Options = { name: PREFERENCES_NAME };
    this.initPromise = preferences.getPreferences(context, options).then((store: preferences.Preferences) => {
      this.store = store;
    });
    this.initPromise.then(() => {
      this.initPromise = null;
    }).catch(() => {
      this.initPromise = null;
    });
    return this.initPromise;
  }

  load(): BaseConfig {
    const defaults: BaseConfig = createMockBaseConfig();
    const loadedName: string = this.readString(KEY_BASE_NAME, defaults.baseName);
    const nameValid: boolean = Validator.baseName(loadedName).valid;
    const loadedSpeed: number = this.readNumber(KEY_SIMULATION_SPEED, defaults.simulationSpeed);
    const speedValid: boolean = Validator.simulationSpeed(loadedSpeed).valid;
    const loadedMode: RunMode = parseRunMode(this.readString(KEY_RUN_MODE, defaults.runMode));
    return {
      baseName: nameValid ? loadedName.trim() : defaults.baseName,
      runMode: loadedMode === RunMode.UNKNOWN ? defaults.runMode : loadedMode,
      simulationSpeed: speedValid ? loadedSpeed : defaults.simulationSpeed,
      automationEnabled: this.readBoolean(KEY_AUTOMATION_ENABLED, defaults.automationEnabled),
      notificationsEnabled: this.readBoolean(KEY_NOTIFICATIONS_ENABLED, defaults.notificationsEnabled)
    };
  }

  async save(config: BaseConfig): Promise<void> {
    const store: preferences.Preferences = this.getStore();
    store.putSync(KEY_BASE_NAME, config.baseName);
    store.putSync(KEY_RUN_MODE, config.runMode);
    store.putSync(KEY_SIMULATION_SPEED, config.simulationSpeed);
    store.putSync(KEY_AUTOMATION_ENABLED, config.automationEnabled);
    store.putSync(KEY_NOTIFICATIONS_ENABLED, config.notificationsEnabled);
    store.putSync(KEY_SETTINGS_VERSION, SETTINGS_VERSION);
    await store.flush();
  }

  hasValues(): boolean {
    return this.getStore().hasSync(KEY_BASE_NAME);
  }

  private getStore(): preferences.Preferences {
    if (this.store === null) {
      throw new Error('Preferences 尚未初始化');
    }
    return this.store;
  }

  private readString(key: string, defaultValue: string): string {
    const value: preferences.ValueType = this.getStore().getSync(key, defaultValue);
    if (typeof value === 'string') {
      return value;
    }
    return defaultValue;
  }

  private readNumber(key: string, defaultValue: number): number {
    const value: preferences.ValueType = this.getStore().getSync(key, defaultValue);
    if (typeof value === 'number') {
      return value;
    }
    return defaultValue;
  }

  private readBoolean(key: string, defaultValue: boolean): boolean {
    const value: preferences.ValueType = this.getStore().getSync(key, defaultValue);
    if (typeof value === 'boolean') {
      return value;
    }
    return defaultValue;
  }
}
