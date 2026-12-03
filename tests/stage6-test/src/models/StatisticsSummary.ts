export interface TrendPoint {
  label: string;
  survival: number;
  power: number;
  water: number;
}

export interface StatisticsSummary {
  totalDevices: number;
  runningDevices: number;
  idleDevices: number;
  faultDevices: number;
  averageHealth: number;
  runningRatio: number;
  idleRatio: number;
  faultRatio: number;
  totalRules: number;
  activeRules: number;
  activeEvents: number;
  resolvedEvents: number;
  averageResourceRatio: number;
  environmentScore: number;
}
