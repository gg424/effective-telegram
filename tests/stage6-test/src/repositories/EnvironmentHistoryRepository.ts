import { relationalStore, ValuesBucket } from '@kit.ArkData';
import { DatabaseSchema } from '../database/DatabaseSchema';
import { EnvironmentState } from '../models/EnvironmentState';
import { EnvironmentHistoryRecord } from '../models/EnvironmentHistoryRecord';

export class EnvironmentHistoryRepository {
  private store: relationalStore.RdbStore;

  constructor(store: relationalStore.RdbStore) {
    this.store = store;
  }

  async append(state: EnvironmentState): Promise<void> {
    const recordedAt: number = state.updatedAt > 0 ? state.updatedAt : Date.now();
    const values: ValuesBucket = {
      temperature: state.temperature,
      humidity: state.humidity,
      oxygen: state.oxygen,
      co2: state.co2,
      soil_moisture: state.soilMoisture,
      recorded_at: recordedAt
    };
    const rowId: number = await this.store.insert(DatabaseSchema.TABLE_ENVIRONMENT_HISTORY, values);
    if (rowId < 0) {
      throw new Error('环境历史写入失败');
    }
  }

  async findLatest(): Promise<EnvironmentHistoryRecord | null> {
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_ENVIRONMENT_HISTORY);
    predicates.orderByDesc('recorded_at');
    predicates.limitAs(1);
    const resultSet: relationalStore.ResultSet =
      await this.store.query(predicates, DatabaseSchema.ENVIRONMENT_HISTORY_COLUMNS);
    try {
      if (resultSet.goToFirstRow()) {
        return this.mapRow(resultSet);
      }
      return null;
    } finally {
      resultSet.close();
    }
  }

  async findRecent(limit: number): Promise<EnvironmentHistoryRecord[]> {
    if (limit <= 0) {
      return [];
    }
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_ENVIRONMENT_HISTORY);
    predicates.orderByDesc('recorded_at');
    predicates.limitAs(limit);
    const resultSet: relationalStore.ResultSet =
      await this.store.query(predicates, DatabaseSchema.ENVIRONMENT_HISTORY_COLUMNS);
    const records: EnvironmentHistoryRecord[] = [];
    try {
      while (resultSet.goToNextRow()) {
        records.push(this.mapRow(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return records;
  }

  async count(): Promise<number> {
    const resultSet: relationalStore.ResultSet =
      await this.store.querySql('SELECT COUNT(*) AS total FROM environment_history');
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
    await this.store.executeSql('DELETE FROM environment_history');
  }

  private mapRow(resultSet: relationalStore.ResultSet): EnvironmentHistoryRecord {
    return {
      id: resultSet.getLong(resultSet.getColumnIndex('id')),
      temperature: resultSet.getDouble(resultSet.getColumnIndex('temperature')),
      humidity: resultSet.getDouble(resultSet.getColumnIndex('humidity')),
      oxygen: resultSet.getDouble(resultSet.getColumnIndex('oxygen')),
      co2: resultSet.getDouble(resultSet.getColumnIndex('co2')),
      soilMoisture: resultSet.getDouble(resultSet.getColumnIndex('soil_moisture')),
      recordedAt: resultSet.getLong(resultSet.getColumnIndex('recorded_at'))
    };
  }
}
