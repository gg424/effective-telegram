import { relationalStore, ValuesBucket } from '@kit.ArkData';
import { DatabaseSchema } from '../database/DatabaseSchema';
import { AutomationRule } from '../models/AutomationRule';
import {
  parseComparisonOperator,
  parseMetricKey,
  parseRuleAction
} from '../models/EnumCodec';

export class AutomationRuleRepository {
  private store: relationalStore.RdbStore;

  constructor(store: relationalStore.RdbStore) {
    this.store = store;
  }

  async insert(rule: AutomationRule): Promise<void> {
    const rowId: number = await this.store.insert(DatabaseSchema.TABLE_RULE, this.toValues(rule));
    if (rowId < 0) {
      throw new Error(`规则写入失败：${rule.id}`);
    }
  }

  async update(rule: AutomationRule): Promise<boolean> {
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_RULE);
    predicates.equalTo('id', rule.id);
    const rows: number = await this.store.update(this.toValues(rule), predicates);
    return rows > 0;
  }

  async findAll(): Promise<AutomationRule[]> {
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_RULE);
    predicates.orderByAsc('priority');
    const resultSet: relationalStore.ResultSet =
      await this.store.query(predicates, DatabaseSchema.RULE_COLUMNS);
    const rules: AutomationRule[] = [];
    try {
      while (resultSet.goToNextRow()) {
        rules.push(this.mapRow(resultSet));
      }
    } finally {
      resultSet.close();
    }
    return rules;
  }

  async findById(id: string): Promise<AutomationRule | null> {
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_RULE);
    predicates.equalTo('id', id);
    const resultSet: relationalStore.ResultSet =
      await this.store.query(predicates, DatabaseSchema.RULE_COLUMNS);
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
    const predicates = new relationalStore.RdbPredicates(DatabaseSchema.TABLE_RULE);
    predicates.equalTo('id', id);
    const rows: number = await this.store.delete(predicates);
    return rows > 0;
  }

  async deleteAll(): Promise<void> {
    await this.store.executeSql('DELETE FROM automation_rules');
  }

  async count(): Promise<number> {
    const resultSet: relationalStore.ResultSet =
      await this.store.querySql('SELECT COUNT(*) AS total FROM automation_rules');
    try {
      if (resultSet.goToFirstRow()) {
        return resultSet.getLong(resultSet.getColumnIndex('total'));
      }
      return 0;
    } finally {
      resultSet.close();
    }
  }

  private toValues(rule: AutomationRule): ValuesBucket {
    return {
      id: rule.id,
      name: rule.name,
      metric: rule.metric,
      compare_operator: rule.compareOperator,
      threshold: rule.threshold,
      target_device_id: rule.targetDeviceId,
      rule_action: rule.ruleAction,
      priority: rule.priority,
      cooldown_seconds: rule.cooldownSeconds,
      enabled: rule.enabled ? 1 : 0,
      last_triggered_at: rule.lastTriggeredAt,
      trigger_count: rule.triggerCount,
      created_at: rule.createdAt
    };
  }

  private mapRow(resultSet: relationalStore.ResultSet): AutomationRule {
    return {
      id: resultSet.getString(resultSet.getColumnIndex('id')),
      name: resultSet.getString(resultSet.getColumnIndex('name')),
      metric: parseMetricKey(resultSet.getString(resultSet.getColumnIndex('metric'))),
      compareOperator: parseComparisonOperator(
        resultSet.getString(resultSet.getColumnIndex('compare_operator'))
      ),
      threshold: resultSet.getDouble(resultSet.getColumnIndex('threshold')),
      targetDeviceId: resultSet.getString(resultSet.getColumnIndex('target_device_id')),
      ruleAction: parseRuleAction(resultSet.getString(resultSet.getColumnIndex('rule_action'))),
      priority: resultSet.getLong(resultSet.getColumnIndex('priority')),
      cooldownSeconds: resultSet.getLong(resultSet.getColumnIndex('cooldown_seconds')),
      enabled: resultSet.getLong(resultSet.getColumnIndex('enabled')) === 1,
      lastTriggeredAt: resultSet.getLong(resultSet.getColumnIndex('last_triggered_at')),
      triggerCount: resultSet.getLong(resultSet.getColumnIndex('trigger_count')),
      createdAt: resultSet.getLong(resultSet.getColumnIndex('created_at'))
    };
  }
}
