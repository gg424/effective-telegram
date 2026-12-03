import { relationalStore, ValuesBucket } from '@kit.ArkData';
import { DatabaseSchema } from '../database/DatabaseSchema';
import { ResourceHistoryRecord } from '../models/ResourceHistoryRecord';
import { ResourceState } from '../models/ResourceState';

export class ResourceHistoryRepository {
  private store: relationalStore.RdbStore;

  constructor(store: relationalStore.RdbStore) {
    this.store = store;
  }

  async append(state: ResourceState): Promise<void> {
    const recordedAt: number = state.updatedAt > 0 ? state.updatedAt : Date.now();
    const values: ValuesBucket = {
      power: state.power,
      water: state.water,
      food: state.food,
      fuel: state.fuel,
      recorded_at: recordedAt
    };
    const rowId: number = await this.store.insert(DatabaseSchema.TABLE_RESOURCE_HISTORY, values);
    if (rowId < 0) {
      throw new Error('资源历史写入失败');
    }
  }

  async findLatest(): Promise<ResourceHistoryRecord | null> {
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_RESOURCE_HISTORY);
    predicates.orderByDesc('recorded_at');
    predicates.limitAs(1);
    const resultSet: relationalStore.ResultSet =
      await this.store.query(predicates, DatabaseSchema.RESOURCE_HISTORY_COLUMNS);
    try {
      if (resultSet.goToFirstRow()) {
        return this.mapRow(resultSet);
      }
      return null;
    } finally {
      resultSet.close();
    }
  }

  async findRecent(limit: number): Promise<ResourceHistoryRecord[]> {
    if (limit <= 0) {
      return [];
    }
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_RESOURCE_HISTORY);
    predicates.orderByDesc('recorded_at');
    predicates.limitAs(limit);
    const resultSet: relationalStore.ResultSet =
      await this.store.query(predicates, DatabaseSchema.RESOURCE_HISTORY_COLUMNS);
    const records: ResourceHistoryRecord[] = [];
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
      await this.store.querySql('SELECT COUNT(*) AS total FROM resource_history');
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
    await this.store.executeSql('DELETE FROM resource_history');
  }

  private mapRow(resultSet: relationalStore.ResultSet): ResourceHistoryRecord {
    return {
      id: resultSet.getLong(resultSet.getColumnIndex('id')),
      power: resultSet.getDouble(resultSet.getColumnIndex('power')),
      water: resultSet.getDouble(resultSet.getColumnIndex('water')),
      food: resultSet.getDouble(resultSet.getColumnIndex('food')),
      fuel: resultSet.getDouble(resultSet.getColumnIndex('fuel')),
      recordedAt: resultSet.getLong(resultSet.getColumnIndex('recorded_at'))
    };
  }
}
