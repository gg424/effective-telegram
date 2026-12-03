export interface EnergyRecord {
  id: number;
  producedKwh: number;
  consumedKwh: number;
  netKwh: number;
  batteryLevel: number;
  recordedAt: number;
}
