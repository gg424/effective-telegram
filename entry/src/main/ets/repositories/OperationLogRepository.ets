import { relationalStore, ValuesBucket } from '@kit.ArkData';
import { DatabaseSchema } from '../database/DatabaseSchema';
import { LogCategory, LogSource } from '../models/Enums';
import { parseLogCategory, parseLogSource } from '../models/EnumCodec';
import { OperationLog } from '../models/OperationLog';

export class OperationLogRepository {
  private store: relationalStore.RdbStore;

  constructor(store: relationalStore.RdbStore) {
    this.store = store;
  }

  async append(
    category: LogCategory,
    message: string,
    detail: string,
    createdAt: number = Date.now(),
    source: LogSource = LogSource.OPERATION
  ): Promise<void> {
    const values: ValuesBucket = {
      category: category,
      source: source,
      message: message,
      detail: detail,
      created_at: createdAt
    };
    const rowId: number = await this.store.insert(DatabaseSchema.TABLE_OPERATION_LOG, values);
    if (rowId < 0) {
      throw new Error('操作日志写入失败');
    }
  }

  async findRecent(limit: number = 50): Promise<OperationLog[]> {
    return this.findRecentInternal(limit, null);
  }

  async findRecentBySource(source: LogSource, limit: number = 50): Promise<OperationLog[]> {
    return this.findRecentInternal(limit, source);
  }

  private async findRecentInternal(
    limit: number,
    source: LogSource | null
  ): Promise<OperationLog[]> {
    if (limit <= 0) {
      return [];
    }
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_OPERATION_LOG);
    if (source !== null) {
      predicates.equalTo('source', source);
    }
    predicates.orderByDesc('created_at');
    predicates.limitAs(limit);
    const resultSet: relationalStore.ResultSet =
      await this.store.query(predicates, DatabaseSchema.OPERATION_LOG_COLUMNS);
    const logs: OperationLog[] = [];
    try {
      while (resultSet.goToNextRow()) {
        logs.push(this.mapRow(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return logs;
  }

  async count(): Promise<number> {
    const resultSet: relationalStore.ResultSet =
      await this.store.querySql('SELECT COUNT(*) AS total FROM operation_logs');
    try {
      if (resultSet.goToFirstRow()) {
        return resultSet.getLong(resultSet.getColumnIndex('total'));
      }
      return 0;
    } finally {
      resultSet.close();
    }
  }

  async deleteAll(): Promise<void> {
    await this.store.executeSql('DELETE FROM operation_logs');
  }

  private mapRow(resultSet: relationalStore.ResultSet): OperationLog {
    return {
      id: resultSet.getLong(resultSet.getColumnIndex('id')),
      category: parseLogCategory(resultSet.getString(resultSet.getColumnIndex('category'))),
      source: parseLogSource(resultSet.getString(resultSet.getColumnIndex('source'))),
      message: resultSet.getString(resultSet.getColumnIndex('message')),
      detail: resultSet.getString(resultSet.getColumnIndex('detail')),
      createdAt: resultSet.getLong(resultSet.getColumnIndex('created_at'))
    };
  }
}
