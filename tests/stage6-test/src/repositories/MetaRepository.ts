import { relationalStore, ValuesBucket } from '@kit.ArkData';
import { DatabaseSchema } from '../database/DatabaseSchema';

export class MetaRepository {
  private store: relationalStore.RdbStore;

  constructor(store: relationalStore.RdbStore) {
    this.store = store;
  }

  async get(key: string): Promise<string | null> {
    const args: relationalStore.ValueType[] = [key];
    const resultSet: relationalStore.ResultSet =
      await this.store.querySql('SELECT value FROM ark_meta WHERE key = ?', args);
    try {
      if (resultSet.goToFirstRow()) {
        return resultSet.getString(resultSet.getColumnIndex('value'));
      }
      return null;
    } finally {
      resultSet.close();
    }
  }

  async set(key: string, value: string): Promise<void> {
    const values: ValuesBucket = { key: key, value: value };
    await this.store.insert(
      DatabaseSchema.TABLE_META,
      values,
      relationalStore.ConflictResolution.ON_CONFLICT_REPLACE
    );
  }
}
