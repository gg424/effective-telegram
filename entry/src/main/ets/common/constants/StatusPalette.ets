import { AppColors } from './AppTheme';
import { DeviceStatus, EventSeverity, EventStatus, RiskLevel, SurvivalLevel } from '../../models/Enums';

export class StatusPalette {
  static deviceColor(status: DeviceStatus): string {
    switch (status) {
      case DeviceStatus.RUNNING:
        return AppColors.success;
      case DeviceStatus.IDLE:
        return AppColors.textSecondary;
      case DeviceStatus.FAULT:
        return AppColors.danger;
      case DeviceStatus.OFFLINE:
        return AppColors.textMuted;
      default:
        return AppColors.textMuted;
    }
  }

  static deviceSoft(status: DeviceStatus): string {
    switch (status) {
      case DeviceStatus.RUNNING:
        return AppColors.successSoft;
      case DeviceStatus.FAULT:
        return AppColors.dangerSoft;
      case DeviceStatus.IDLE:
        return AppColors.surfaceRaised;
      default:
        return AppColors.surfaceRaised;
    }
  }

  static severityColor(severity: EventSeverity): string {
    switch (severity) {
      case EventSeverity.INFO:
        return AppColors.accent;
      case EventSeverity.WARNING:
        return AppColors.warning;
      case EventSeverity.CRITICAL:
        return AppColors.danger;
      default:
        return AppColors.textMuted;
    }
  }

  static severitySoft(severity: EventSeverity): string {
    switch (severity) {
      case EventSeverity.INFO:
        return AppColors.accentSoft;
      case EventSeverity.WARNING:
        return AppColors.warningSoft;
      case EventSeverity.CRITICAL:
        return AppColors.dangerSoft;
      default:
        return AppColors.surfaceRaised;
    }
  }

  static eventStatusColor(status: EventStatus): string {
    return status === EventStatus.ACTIVE ? AppColors.warning : AppColors.success;
  }

  static eventStatusSoft(status: EventStatus): string {
    return status === EventStatus.ACTIVE ? AppColors.warningSoft : AppColors.successSoft;
  }

  static resourceColor(ratio: number): string {
    if (ratio <= 0.2) {
      return AppColors.danger;
    }
    if (ratio <= 0.4) {
      return AppColors.warning;
    }
    return AppColors.success;
  }

  static resourceSoft(ratio: number): string {
    if (ratio <= 0.2) {
      return AppColors.dangerSoft;
    }
    if (ratio <= 0.4) {
      return AppColors.warningSoft;
    }
    return AppColors.successSoft;
  }

  static resourceLabel(ratio: number): string {
    if (ratio <= 0.2) {
      return '告急';
    }
    if (ratio <= 0.4) {
      return '偏低';
    }
    if (ratio <= 0.7) {
      return '正常';
    }
    return '充足';
  }

  static survivalColor(level: SurvivalLevel): string {
    switch (level) {
      case SurvivalLevel.STABLE:
        return AppColors.success;
      case SurvivalLevel.ALERT:
        return AppColors.warning;
      case SurvivalLevel.DANGER:
      case SurvivalLevel.CRITICAL:
        return AppColors.danger;
      default:
        return AppColors.textMuted;
    }
  }

  static survivalSoft(level: SurvivalLevel): string {
    switch (level) {
      case SurvivalLevel.STABLE:
        return AppColors.successSoft;
      case SurvivalLevel.ALERT:
        return AppColors.warningSoft;
      case SurvivalLevel.DANGER:
      case SurvivalLevel.CRITICAL:
        return AppColors.dangerSoft;
      default:
        return AppColors.surfaceRaised;
    }
  }

  static healthColor(health: number): string {
    if (health < 50) {
      return AppColors.danger;
    }
    if (health < 80) {
      return AppColors.warning;
    }
    return AppColors.success;
  }

  static riskColor(level: RiskLevel): string {
    switch (level) {
      case RiskLevel.LOW:
        return AppColors.success;
      case RiskLevel.MODERATE:
        return AppColors.warning;
      case RiskLevel.HIGH:
      case RiskLevel.CRITICAL:
        return AppColors.danger;
      default:
        return AppColors.textMuted;
    }
  }

  static riskSoft(level: RiskLevel): string {
    switch (level) {
      case RiskLevel.LOW:
        return AppColors.successSoft;
      case RiskLevel.MODERATE:
        return AppColors.warningSoft;
      case RiskLevel.HIGH:
      case RiskLevel.CRITICAL:
        return AppColors.dangerSoft;
      default:
        return AppColors.surfaceRaised;
    }
  }
}
