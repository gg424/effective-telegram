export class SimulationConstants {
  static readonly TICK_INTERVAL_MS: number = 3000;
  static readonly SIMULATED_HOURS_PER_TICK: number = 1;

  static readonly POWER_OFF_THRESHOLD: number = 0.2;
  static readonly POWER_RESTORE_THRESHOLD: number = 5;
  static readonly GENERATOR_FUEL_MIN: number = 0.2;
  static readonly LOW_RESOURCE_ENTER: number = 0.2;
  static readonly LOW_RESOURCE_EXIT: number = 0.3;
  static readonly RESOURCE_CRITICAL: number = 0.1;

  static readonly DEVICE_FAULT_HEALTH: number = 8;
  static readonly DEVICE_REPAIR_HEALTH: number = 20;
  static readonly DEVICE_MAINTENANCE_THRESHOLD: number = 90;

  static readonly POWER_DRAW_ECO: number = 0.8;
  static readonly POWER_DRAW_EMERGENCY: number = 1.15;
  static readonly PRODUCTION_ECO: number = 0.9;
  static readonly PRODUCTION_EMERGENCY: number = 1.1;
  static readonly CONSUMPTION_ECO: number = 0.85;
  static readonly CONSUMPTION_EMERGENCY: number = 1.2;
  static readonly ENV_EFFECT_ECO: number = 0.85;
  static readonly ENV_EFFECT_EMERGENCY: number = 1.15;

  static readonly BASE_WATER_PER_HOUR: number = 2.0;
  static readonly BASE_FOOD_PER_HOUR: number = 1.2;
  static readonly WATER_PURIFIER_RATE: number = 3.0;
  static readonly HYDROPONICS_WATER_RATE: number = 1.0;
  static readonly HYDROPONICS_FOOD_RATE: number = 2.0;
  static readonly GENERATOR_FUEL_RATE: number = 0.8;

  static readonly WEAR_BASE_PER_HOUR: number = 0.25;
  static readonly WEAR_LOAD_FACTOR: number = 0.15;
  static readonly ENV_STRESS_WEAR: number = 0.15;
  static readonly IDLE_RECOVERY_PER_HOUR: number = 0.08;

  static readonly HAZARD_DEVICE_HEALTH_LOSS: number = 12;
  static readonly HAZARD_RECOVERY_HEALTH: number = 25;
  static readonly PIPE_LEAK_WATER_PER_HOUR: number = 2.5;
  static readonly PIPE_LEAK_HUMIDITY_PER_HOUR: number = 0.3;
  static readonly PIPE_LEAK_SOIL_PER_HOUR: number = 0.2;
  static readonly ENERGY_CRISIS_POWER_PER_HOUR: number = 1.5;
  static readonly ENERGY_CRISIS_TEMP_PER_HOUR: number = 0.15;
  static readonly ENERGY_CRISIS_CO2_PER_HOUR: number = 8;
  static readonly EXTERNAL_DEFENSE_WEAR_PER_HOUR: number = 0.25;
  static readonly EXTERNAL_TEMP_PER_HOUR: number = 0.1;
  static readonly EXTERNAL_CO2_PER_HOUR: number = 4;
  static readonly GENERATOR_LOSS_TEMP_PER_HOUR: number = 0.1;
  static readonly WATER_FAILURE_HUMIDITY_PER_HOUR: number = 0.1;
  static readonly WATER_FAILURE_SOIL_PER_HOUR: number = 0.2;
  static readonly AIR_FAILURE_OXYGEN_PER_HOUR: number = 0.02;
  static readonly AIR_FAILURE_CO2_PER_HOUR: number = 6;
  static readonly TEMP_CONTROL_DRIFT_PER_HOUR: number = 0.2;
}
