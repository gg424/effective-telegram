import { AutomationRule } from './AutomationRule';
import { BaseConfig } from './BaseConfig';
import { DashboardSummary, ResourceStatus } from './DashboardSummary';
import { Device } from './Device';
import { DiagnosisItem } from './DiagnosisItem';
import { DisasterEvent } from './DisasterEvent';
import { EnergyRecord } from './EnergyRecord';
import {
  ComparisonOperator,
  DeviceType,
  MetricKey,
  RuleAction
} from './Enums';
import { EnvironmentState } from './EnvironmentState';
import { ResourceFlow } from './ResourceFlow';
import { ResourceState } from './ResourceState';
import { SimulationStatus } from './SimulationStatus';
import { StatisticsSummary, TrendPoint } from './StatisticsSummary';
import { SurvivalAssessment } from './SurvivalAssessment';

export interface MockSnapshot {
  devices: Device[];
  environment: EnvironmentState;
  resources: ResourceState;
  rules: AutomationRule[];
  events: DisasterEvent[];
  baseConfig: BaseConfig;
  resourceStatuses: ResourceStatus[];
  resourceFlow: ResourceFlow;
  latestEnergy: EnergyRecord | null;
  simulation: SimulationStatus;
  summary: DashboardSummary;
  survival: SurvivalAssessment;
  diagnoses: DiagnosisItem[];
  statistics: StatisticsSummary;
  trend: TrendPoint[];
  updatedAt: number;
}

export interface ActionResult {
  success: boolean;
  message: string;
}

export interface AddDeviceInput {
  name: string;
  type: DeviceType;
  powerDrawWatts: number;
  powerOutputWatts: number;
}

export interface AddRuleInput {
  name: string;
  metric: MetricKey;
  compareOperator: ComparisonOperator;
  threshold: number;
  targetDeviceId: string;
  ruleAction: RuleAction;
  cooldownSeconds: number;
}

export type MockListener = (snapshot: MockSnapshot) => void;
