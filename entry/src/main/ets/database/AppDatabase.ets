import { common } from '@kit.AbilityKit';
import { relationalStore } from '@kit.ArkData';
import { toError } from '../utils/ErrorUtils';
import { Logger } from '../utils/Logger';
import { DatabaseSchema } from './DatabaseSchema';

const TAG: string = 'AppDatabase';

export class AppDatabase {
  private static instance: AppDatabase | null = null;
  private store: relationalStore.RdbStore | null = null;
  private initPromise: Promise<void> | null = null;
  private context: common.Context | null = null;

  static getInstance(): AppDatabase {
    if (AppDatabase.instance === null) {
      AppDatabase.instance = new AppDatabase();
    }
    return AppDatabase.instance;
  }

  setContext(context: common.Context): void {
    this.context = context;
  }

  initialize(context?: common.Context): Promise<void> {
    if (this.store !== null) {
      return Promise.resolve();
    }
    if (this.initPromise !== null) {
      return this.initPromise;
    }
    const target: common.Context | null = context !== undefined ? context : this.context;
    if (target === null) {
      return Promise.reject(new Error('数据库上下文尚未初始化'));
    }
    this.initPromise = this.open(target);
    this.initPromise.then(() => {
      this.initPromise = null;
    }).catch(() => {
      this.initPromise = null;
    });
    return this.initPromise;
  }

  getStore(): relationalStore.RdbStore {
    if (this.store === null) {
      throw new Error('数据库尚未初始化');
    }
    return this.store;
  }

  isOpen(): boolean {
    return this.store !== null;
  }

  async close(): Promise<void> {
    if (this.store !== null) {
      await this.store.close();
      this.store = null;
    }
  }

  private async open(context: common.Context): Promise<void> {
    const config: relationalStore.StoreConfig = {
      name: DatabaseSchema.DB_NAME,
      securityLevel: relationalStore.SecurityLevel.S1
    };
    const store: relationalStore.RdbStore = await relationalStore.getRdbStore(context, config);
    try {
      const currentVersion: number = store.version;
      if (currentVersion > DatabaseSchema.DB_VERSION) {
        throw new Error(
          `数据库版本 ${currentVersion} 高于应用支持版本 ${DatabaseSchema.DB_VERSION}，已停止写入以保护数据`
        );
      }
      if (currentVersion < DatabaseSchema.DB_VERSION) {
        await this.applyMigrations(store, currentVersion);
      }
      this.store = store;
      Logger.info(TAG, `数据库已打开，版本 ${store.version}`);
    } catch (error) {
      await this.closeQuietly(store);
      this.store = null;
      throw toError(error);
    }
  }

  private async applyMigrations(store: relationalStore.RdbStore, fromVersion: number): Promise<void> {
    const migrations: string[][] = DatabaseSchema.migrations();
    if (fromVersion < 0 || fromVersion >= migrations.length) {
      throw new Error(`缺少数据库迁移脚本，当前版本 ${fromVersion}`);
    }
    store.beginTransaction();
    let committed: boolean = false;
    try {
      for (let version = fromVersion; version < DatabaseSchema.DB_VERSION; version++) {
        const statements: string[] = migrations[version];
        for (const statement of statements) {
          await store.executeSql(statement);
        }
      }
      store.commit();
      committed = true;
    } catch (error) {
      if (!committed) {
        try {
          store.rollBack();
        } catch (rollbackError) {
          Logger.warn(TAG, '数据库迁移回滚失败');
        }
      }
      throw toError(error);
    }
    store.version = DatabaseSchema.DB_VERSION;
    Logger.info(TAG, `数据库迁移完成：${fromVersion} -> ${DatabaseSchema.DB_VERSION}`);
  }

  private async closeQuietly(store: relationalStore.RdbStore): Promise<void> {
    try {
      await store.close();
    } catch (error) {
      Logger.warn(TAG, '数据库关闭失败，将继续抛出原始错误');
    }
  }
}
