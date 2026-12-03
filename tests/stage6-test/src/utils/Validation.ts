import { AppConstants, AppLimits } from '../common/constants/AppConstants';
import { MetricKey } from '../models/Enums';

export interface ValidationResult {
  valid: boolean;
  message: string;
}

export class Validator {
  static requiredText(
    value: string,
    label: string,
    minLength: number,
    maxLength: number
  ): ValidationResult {
    const trimmed: string = value.trim();
    if (trimmed.length === 0) {
      return invalid(`${label}不能为空`);
    }
    if (trimmed.length < minLength) {
      return invalid(`${label}至少需要 ${minLength} 个字符`);
    }
    if (trimmed.length > maxLength) {
      return invalid(`${label}不能超过 ${maxLength} 个字符`);
    }
    return valid();
  }

  static range(value: number, min: number, max: number, label: string): ValidationResult {
    if (!Number.isFinite(value)) {
      return invalid(`${label}必须是有效数字`);
    }
    if (value < min || value > max) {
      return invalid(`${label}必须在 ${min} 到 ${max} 之间`);
    }
    return valid();
  }

  static deviceName(value: string): ValidationResult {
    return Validator.requiredText(
      value,
      '设备名称',
      AppConstants.DEVICE_NAME_MIN_LENGTH,
      AppConstants.DEVICE_NAME_MAX_LENGTH
    );
  }

  static baseName(value: string): ValidationResult {
    return Validator.requiredText(
      value,
      '基地名称',
      AppConstants.BASE_NAME_MIN_LENGTH,
      AppConstants.BASE_NAME_MAX_LENGTH
    );
  }

  static simulationSpeed(value: number): ValidationResult {
    return Validator.range(
      value,
      AppConstants.SIMULATION_SPEED_MIN,
      AppConstants.SIMULATION_SPEED_MAX,
      '仿真速度'
    );
  }

  static metricValue(metric: MetricKey, value: number): ValidationResult {
    switch (metric) {
      case MetricKey.TEMPERATURE:
        return Validator.range(value, AppLimits.TEMPERATURE_MIN, AppLimits.TEMPERATURE_MAX, '温度');
      case MetricKey.HUMIDITY:
        return Validator.range(value, AppLimits.HUMIDITY_MIN, AppLimits.HUMIDITY_MAX, '湿度');
      case MetricKey.OXYGEN:
        return Validator.range(value, AppLimits.OXYGEN_MIN, AppLimits.OXYGEN_MAX, '氧气浓度');
      case MetricKey.CO2:
        return Validator.range(value, AppLimits.CO2_MIN, AppLimits.CO2_MAX, '二氧化碳浓度');
      case MetricKey.SOIL_MOISTURE:
        return Validator.range(
          value,
          AppLimits.SOIL_MOISTURE_MIN,
          AppLimits.SOIL_MOISTURE_MAX,
          '土壤湿度'
        );
      case MetricKey.POWER:
        return Validator.range(value, AppLimits.POWER_MIN, AppLimits.POWER_MAX, '电力');
      case MetricKey.WATER:
        return Validator.range(value, AppLimits.WATER_MIN, AppLimits.WATER_MAX, '水源');
      case MetricKey.FOOD:
        return Validator.range(value, AppLimits.FOOD_MIN, AppLimits.FOOD_MAX, '食物');
      case MetricKey.FUEL:
        return Validator.range(value, AppLimits.FUEL_MIN, AppLimits.FUEL_MAX, '燃料');
      default:
        return invalid('不支持的指标类型');
    }
  }

  static ruleThreshold(metric: MetricKey, value: number): ValidationResult {
    return Validator.metricValue(metric, value);
  }
}

function valid(): ValidationResult {
  return { valid: true, message: '' };
}

function invalid(message: string): ValidationResult {
  return { valid: false, message: message };
}
