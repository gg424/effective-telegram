export class AppConstants {
  static readonly APP_NAME: string = '末日方舟';
  static readonly APP_NAME_EN: string = 'ARK SURVIVAL';
  static readonly APP_TAGLINE: string = 'BASE CONTROL';
  static readonly DEFAULT_BASE_NAME: string = '方舟一号';
  static readonly DEVICE_NAME_MIN_LENGTH: number = 2;
  static readonly DEVICE_NAME_MAX_LENGTH: number = 20;
  static readonly BASE_NAME_MIN_LENGTH: number = 2;
  static readonly BASE_NAME_MAX_LENGTH: number = 20;
  static readonly SIMULATION_SPEED_MIN: number = 0.5;
  static readonly SIMULATION_SPEED_MAX: number = 4;
}

export class AppLimits {
  static readonly TEMPERATURE_MIN: number = -20;
  static readonly TEMPERATURE_MAX: number = 50;
  static readonly HUMIDITY_MIN: number = 0;
  static readonly HUMIDITY_MAX: number = 100;
  static readonly OXYGEN_MIN: number = 15;
  static readonly OXYGEN_MAX: number = 25;
  static readonly CO2_MIN: number = 300;
  static readonly CO2_MAX: number = 5000;
  static readonly SOIL_MOISTURE_MIN: number = 0;
  static readonly SOIL_MOISTURE_MAX: number = 100;
  static readonly POWER_MIN: number = 0;
  static readonly POWER_MAX: number = 100;
  static readonly WATER_MIN: number = 0;
  static readonly WATER_MAX: number = 500;
  static readonly FOOD_MIN: number = 0;
  static readonly FOOD_MAX: number = 300;
  static readonly FUEL_MIN: number = 0;
  static readonly FUEL_MAX: number = 200;
}
