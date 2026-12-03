import { RunMode } from './Enums';

export interface BaseConfig {
  baseName: string;
  runMode: RunMode;
  simulationSpeed: number;
  automationEnabled: boolean;
  notificationsEnabled: boolean;
}
