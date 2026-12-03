import { relationalStore, ValuesBucket } from '@kit.ArkData';
import { DatabaseSchema } from '../database/DatabaseSchema';
import { EnergyRecord } from '../models/EnergyRecord';

export class EnergyRecordRepository {
  private store: relationalStore.RdbStore;

  constructor(store: relationalStore.RdbStore) {
    this.store = store;
  }

  async append(record: EnergyRecord): Promise<number> {
    const values: ValuesBucket = {
      produced_kwh: record.producedKwh,
      consumed_kwh: record.consumedKwh,
      net_kwh: record.netKwh,
      battery_level: record.batteryLevel,
      recorded_at: record.recordedAt
    };
    const rowId: number = await this.store.insert(DatabaseSchema.TABLE_ENERGY_RECORD, values);
    if (rowId < 0) {
      throw new Error('能耗记录写入失败');
    }
    return rowId;
  }

  async findLatest(): Promise<EnergyRecord | null> {
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_ENERGY_RECORD);
    predicates.orderByDesc('recorded_at');
    predicates.limitAs(1);
    const resultSet: relationalStore.ResultSet =
      await this.store.query(predicates, DatabaseSchema.ENERGY_RECORD_COLUMNS);
    try {
      if (resultSet.goToFirstRow()) {
        return this.mapRow(resultSet);
      }
      return null;
    } finally {
      resultSet.close();
    }
  }

  async findRecent(limit: number): Promise<EnergyRecord[]> {
    if (limit <= 0) {
      return [];
    }
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_ENERGY_RECORD);
    predicates.orderByDesc('recorded_at');
    predicates.limitAs(limit);
    const resultSet: relationalStore.ResultSet =
      await this.store.query(predicates, DatabaseSchema.ENERGY_RECORD_COLUMNS);
    const records: EnergyRecord[] = [];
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
      await this.store.querySql('SELECT COUNT(*) AS total FROM energy_records');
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
    await this.store.executeSql('DELETE FROM energy_records');
  }

  private mapRow(resultSet: relationalStore.ResultSet): EnergyRecord {
    return {
      id: resultSet.getLong(resultSet.getColumnIndex('id')),
      producedKwh: resultSet.getDouble(resultSet.getColumnIndex('produced_kwh')),
      consumedKwh: resultSet.getDouble(resultSet.getColumnIndex('consumed_kwh')),
      netKwh: resultSet.getDouble(resultSet.getColumnIndex('net_kwh')),
      batteryLevel: resultSet.getDouble(resultSet.getColumnIndex('battery_level')),
      recordedAt: resultSet.getLong(resultSet.getColumnIndex('recorded_at'))
    };
  }
}
