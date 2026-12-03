import { relationalStore, ValuesBucket } from '@kit.ArkData';
import { DatabaseSchema } from '../database/DatabaseSchema';
import { DisasterEvent } from '../models/DisasterEvent';
import { parseEventSeverity, parseEventStatus, parseEventType } from '../models/EnumCodec';

export class EventRepository {
  private store: relationalStore.RdbStore;

  constructor(store: relationalStore.RdbStore) {
    this.store = store;
  }

  async insert(event: DisasterEvent): Promise<void> {
    const rowId: number = await this.store.insert(DatabaseSchema.TABLE_EVENT, this.toValues(event));
    if (rowId < 0) {
      throw new Error(`事件写入失败：${event.id}`);
    }
  }

  async update(event: DisasterEvent): Promise<boolean> {
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_EVENT);
    predicates.equalTo('id', event.id);
    const rows: number = await this.store.update(this.toValues(event), predicates);
    return rows > 0;
  }

  async findAll(): Promise<DisasterEvent[]> {
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_EVENT);
    predicates.orderByDesc('started_at');
    const resultSet: relationalStore.ResultSet =
      await this.store.query(predicates, DatabaseSchema.EVENT_COLUMNS);
    const events: DisasterEvent[] = [];
    try {
      while (resultSet.goToNextRow()) {
        events.push(this.mapRow(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return events;
  }

  async findById(id: string): Promise<DisasterEvent | null> {
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_EVENT);
    predicates.equalTo('id', id);
    const resultSet: relationalStore.ResultSet =
      await this.store.query(predicates, DatabaseSchema.EVENT_COLUMNS);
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
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_EVENT);
    predicates.equalTo('id', id);
    const rows: number = await this.store.delete(predicates);
    return rows > 0;
  }

  async deleteAll(): Promise<void> {
    await this.store.executeSql('DELETE FROM events');
  }

  async count(): Promise<number> {
    const resultSet: relationalStore.ResultSet =
      await this.store.querySql('SELECT COUNT(*) AS total FROM events');
    try {
      if (resultSet.goToFirstRow()) {
        return resultSet.getLong(resultSet.getColumnIndex('total'));
      }
      return 0;
    } finally {
      resultSet.close();
    }
  }

  private toValues(event: DisasterEvent): ValuesBucket {
    return {
      id: event.id,
      type: event.type,
      title: event.title,
      description: event.description,
      severity: event.severity,
      status: event.status,
      started_at: event.startedAt,
      resolved_at: event.resolvedAt,
      affected_device_id: event.affectedDeviceId,
      resolution: event.resolution
    };
  }

  private mapRow(resultSet: relationalStore.ResultSet): DisasterEvent {
    return {
      id: resultSet.getString(resultSet.getColumnIndex('id')),
      type: parseEventType(resultSet.getString(resultSet.getColumnIndex('type'))),
      title: resultSet.getString(resultSet.getColumnIndex('title')),
      description: resultSet.getString(resultSet.getColumnIndex('description')),
      severity: parseEventSeverity(resultSet.getString(resultSet.getColumnIndex('severity'))),
      status: parseEventStatus(resultSet.getString(resultSet.getColumnIndex('status'))),
      startedAt: resultSet.getLong(resultSet.getColumnIndex('started_at')),
      resolvedAt: resultSet.getLong(resultSet.getColumnIndex('resolved_at')),
      affectedDeviceId: resultSet.getString(resultSet.getColumnIndex('affected_device_id')),
      resolution: resultSet.getString(resultSet.getColumnIndex('resolution'))
    };
  }
}
