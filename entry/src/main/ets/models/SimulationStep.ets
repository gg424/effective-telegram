import { AutomationRule } from './AutomationRule';
import { BaseConfig } from './BaseConfig';
import { Device } from './Device';
import { DisasterEvent } from './DisasterEvent';
import { EnergyRecord } from './EnergyRecord';
import { EnvironmentState } from './EnvironmentState';
import { LogCategory } from './Enums';
import { ResourceFlow } from './ResourceFlow';
import { ResourceState } from './ResourceState';

export interface SimulationTickInput {
  devices: Device[];
  environment: EnvironmentState;
  resources: ResourceState;
  rules: AutomationRule[];
  events: DisasterEvent[];
  config: BaseConfig;
  tickIndex: number;
  now: number;
  simulatedHours: number;
}

export interface SimulationLogEntry {
  category: LogCategory;
  message: string;
  detail: string;
}

export interface SimulationTickResult {
  devices: Device[];
  environment: EnvironmentState;
  resources: ResourceState;
  rules: AutomationRule[];
  events: DisasterEvent[];
  newEvents: DisasterEvent[];
  updatedEvents: DisasterEvent[];
  logs: SimulationLogEntry[];
  energy: EnergyRecord;
  flow: ResourceFlow;
  firedRuleIds: string[];
}
