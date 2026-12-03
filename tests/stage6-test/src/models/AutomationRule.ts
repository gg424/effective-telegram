import { ComparisonOperator, MetricKey, RuleAction } from './Enums';

export interface AutomationRule {
  id: string;
  name: string;
  metric: MetricKey;
  compareOperator: ComparisonOperator;
  threshold: number;
  targetDeviceId: string;
  ruleAction: RuleAction;
  priority: number;
  cooldownSeconds: number;
  enabled: boolean;
  lastTriggeredAt: number;
  triggerCount: number;
  createdAt: number;
}
