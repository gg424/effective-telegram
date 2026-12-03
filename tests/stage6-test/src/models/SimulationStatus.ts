export interface SimulationStatus {
  running: boolean;
  tickCount: number;
  simulatedHours: number;
  lastTickAt: number;
  lastDurationMs: number;
  lastError: string;
}
