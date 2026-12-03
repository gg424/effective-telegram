import { EventSeverity, EventStatus, EventType } from './Enums';

export interface DisasterEvent {
  id: string;
  type: EventType;
  title: string;
  description: string;
  severity: EventSeverity;
  status: EventStatus;
  startedAt: number;
  resolvedAt: number;
  affectedDeviceId: string;
  resolution: string;
}
