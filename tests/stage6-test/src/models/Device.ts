import { DeviceStatus, DeviceType } from './Enums';

export interface Device {
  id: string;
  name: string;
  type: DeviceType;
  enabled: boolean;
  powerDrawWatts: number;
  powerOutputWatts: number;
  health: number;
  status: DeviceStatus;
  faultCode: string;
  runtimeSeconds: number;
  lastUpdatedAt: number;
}
