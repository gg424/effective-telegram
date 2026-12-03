import { DeviceStatus } from './Enums';

export interface DeviceHistoryRecord {
  id: number;
  deviceId: string;
  deviceName: string;
  status: DeviceStatus;
  enabled: boolean;
  health: number;
  faultCode: string;
  runtimeSeconds: number;
  reason: string;
  recordedAt: number;
}
