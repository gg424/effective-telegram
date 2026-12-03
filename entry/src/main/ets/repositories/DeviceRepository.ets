import { relationalStore, ValuesBucket } from '@kit.ArkData';
import { DatabaseSchema } from '../database/DatabaseSchema';
import { Device } from '../models/Device';
import { parseDeviceStatus, parseDeviceType } from '../models/EnumCodec';

export class DeviceRepository {
  private store: relationalStore.RdbStore;

  constructor(store: relationalStore.RdbStore) {
    this.store = store;
  }

  async insert(device: Device): Promise<void> {
    const rowId: number = await this.store.insert(DatabaseSchema.TABLE_DEVICE, this.toValues(device));
    if (rowId < 0) {
      throw new Error(`设备写入失败：${device.id}`);
    }
  }

  async update(device: Device): Promise<boolean> {
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_DEVICE);
    predicates.equalTo('id', device.id);
    const rows: number = await this.store.update(this.toValues(device), predicates);
    return rows > 0;
  }

  async findAll(): Promise<Device[]> {
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_DEVICE);
    predicates.orderByAsc('id');
    const resultSet: relationalStore.ResultSet =
      await this.store.query(predicates, DatabaseSchema.DEVICE_COLUMNS);
    const devices: Device[] = [];
    try {
      while (resultSet.goToNextRow()) {
        devices.push(this.mapRow(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return devices;
  }

  async findById(id: string): Promise<Device | null> {
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_DEVICE);
    predicates.equalTo('id', id);
    const resultSet: relationalStore.ResultSet =
      await this.store.query(predicates, DatabaseSchema.DEVICE_COLUMNS);
    try {
      if (resultSet.goToFirstRow()) {
        return this.mapRow(resultSet);
      }
      return null;
    } finally {
      resultSet.close();
    }
  }

  async deleteById(id: string): Promise<boolean> {
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_DEVICE);
    predicates.equalTo('id', id);
    const rows: number = await this.store.delete(predicates);
    return rows > 0;
  }

  async deleteAll(): Promise<void> {
    await this.store.executeSql('DELETE FROM devices');
  }

  async count(): Promise<number> {
    const resultSet: relationalStore.ResultSet =
      await this.store.querySql('SELECT COUNT(*) AS total FROM devices');
    try {
      if (resultSet.goToFirstRow()) {
        return resultSet.getLong(resultSet.getColumnIndex('total'));
      }
      return 0;
    } finally {
      resultSet.close();
    }
  }

  private toValues(device: Device): ValuesBucket {
    return {
      id: device.id,
      name: device.name,
      type: device.type,
      enabled: device.enabled ? 1 : 0,
      power_draw_watts: device.powerDrawWatts,
      power_output_watts: device.powerOutputWatts,
      health: device.health,
      status: device.status,
      fault_code: device.faultCode,
      runtime_seconds: device.runtimeSeconds,
      last_updated_at: device.lastUpdatedAt
    };
  }

  private mapRow(resultSet: relationalStore.ResultSet): Device {
    return {
      id: resultSet.getString(resultSet.getColumnIndex('id')),
      name: resultSet.getString(resultSet.getColumnIndex('name')),
      type: parseDeviceType(resultSet.getString(resultSet.getColumnIndex('type'))),
      enabled: resultSet.getLong(resultSet.getColumnIndex('enabled')) === 1,
      powerDrawWatts: resultSet.getDouble(resultSet.getColumnIndex('power_draw_watts')),
      powerOutputWatts: resultSet.getDouble(resultSet.getColumnIndex('power_output_watts')),
      health: resultSet.getDouble(resultSet.getColumnIndex('health')),
      status: parseDeviceStatus(resultSet.getString(resultSet.getColumnIndex('status'))),
      faultCode: resultSet.getString(resultSet.getColumnIndex('fault_code')),
      runtimeSeconds: resultSet.getLong(resultSet.getColumnIndex('runtime_seconds')),
      lastUpdatedAt: resultSet.getLong(resultSet.getColumnIndex('last_updated_at'))
    };
  }
}
