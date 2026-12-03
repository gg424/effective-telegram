import { relationalStore, ValuesBucket } from '@kit.ArkData';
import { DatabaseSchema } from '../database/DatabaseSchema';
import { DeviceHistoryRecord } from '../models/DeviceHistoryRecord';
import { parseDeviceStatus } from '../models/EnumCodec';

export class DeviceHistoryRepository {
  private store: relationalStore.RdbStore;

  constructor(store: relationalStore.RdbStore) {
    this.store = store;
  }

  async append(record: DeviceHistoryRecord): Promise<number> {
    const values: ValuesBucket = {
      device_id: record.deviceId,
      device_name: record.deviceName,
      status: record.status,
      enabled: record.enabled ? 1 : 0,
      health: record.health,
      fault_code: record.faultCode,
      runtime_seconds: record.runtimeSeconds,
      reason: record.reason,
      recorded_at: record.recordedAt
    };
    const rowId: number = await this.store.insert(DatabaseSchema.TABLE_DEVICE_HISTORY, values);
    if (rowId < 0) {
      throw new Error(`设备历史写入失败：${record.deviceId}`);
    }
    return rowId;
  }

  async findRecent(limit: number = 50, deviceId: string = ''): Promise<DeviceHistoryRecord[]> {
    if (limit <= 0) {
      return [];
    }
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_DEVICE_HISTORY);
    if (deviceId.length > 0) {
      predicates.equalTo('device_id', deviceId);
    }
    predicates.orderByDesc('recorded_at');
    predicates.limitAs(limit);
    const resultSet: relationalStore.ResultSet =
      await this.store.query(predicates, DatabaseSchema.DEVICE_HISTORY_COLUMNS);
    const records: DeviceHistoryRecord[] = [];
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
      await this.store.querySql('SELECT COUNT(*) AS total FROM device_history');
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
    await this.store.executeSql('DELETE FROM device_history');
  }

  private mapRow(resultSet: relationalStore.ResultSet): DeviceHistoryRecord {
    return {
      id: resultSet.getLong(resultSet.getColumnIndex('id')),
      deviceId: resultSet.getString(resultSet.getColumnIndex('device_id')),
      deviceName: resultSet.getString(resultSet.getColumnIndex('device_name')),
      status: parseDeviceStatus(resultSet.getString(resultSet.getColumnIndex('status'))),
      enabled: resultSet.getLong(resultSet.getColumnIndex('enabled')) === 1,
      health: resultSet.getDouble(resultSet.getColumnIndex('health')),
      faultCode: resultSet.getString(resultSet.getColumnIndex('fault_code')),
      runtimeSeconds: resultSet.getLong(resultSet.getColumnIndex('runtime_seconds')),
      reason: resultSet.getString(resultSet.getColumnIndex('reason')),
      recordedAt: resultSet.getLong(resultSet.getColumnIndex('recorded_at'))
    };
  }
}
