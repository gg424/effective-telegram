import { EventSeverity, EventType } from './Enums';

export interface HazardDefinition {
  type: EventType;
  title: string;
  severity: EventSeverity;
  targetLabel: string;
  recoveryLabel: string;
  description: string;
}
