import { EventSeverity, MetricKey, RiskLevel, SurvivalLevel } from './Enums';

export interface ResourceStatus {
  metric: MetricKey;
  label: string;
  value: number;
  capacity: number;
  ratio: number;
  unit: string;
  netRate: number;
  sustainHours: number;
}

export interface DashboardAlert {
  title: string;
  detail: string;
  severity: EventSeverity;
}

export interface DashboardSummary {
  survivalIndex: number;
  level: SurvivalLevel;
  levelLabel: string;
  riskLevel: RiskLevel;
  riskLabel: string;
  riskReasons: string[];
  runningDevices: number;
  totalDevices: number;
  faultDevices: number;
  activeEvents: number;
  netPowerKw: number;
  environmentOk: boolean;
  alerts: DashboardAlert[];
}
