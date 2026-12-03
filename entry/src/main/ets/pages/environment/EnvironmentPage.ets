import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';
import { StatusPalette } from '../../common/constants/StatusPalette';
import { AppCard } from '../../components/common/AppCard';
import { FeedbackBanner } from '../../components/common/FeedbackBanner';
import { LoadingState } from '../../components/common/LoadingState';
import { PageHeader } from '../../components/common/PageHeader';
import { ProgressBar } from '../../components/common/ProgressBar';
import { SectionHeader } from '../../components/common/SectionHeader';
import { SelectorChip } from '../../components/common/SelectorChip';
import { StatusPill } from '../../components/common/StatusPill';
import { Device } from '../../models/Device';
import {
  DeviceStatus,
  DeviceType,
  EnvironmentPreset
} from '../../models/Enums';
import { ActionResult, MockListener, MockSnapshot } from '../../models/MockSnapshot';
import { MockService } from '../../services/MockService';
import { Formatter } from '../../utils/Formatter';

@Component
export struct EnvironmentPage {
  @State snapshot: MockSnapshot = MockService.getInstance().getSnapshot();
  @State loading: boolean = true;
  @State refreshing: boolean = false;
  @State activePreset: EnvironmentPreset = EnvironmentPreset.NORMAL;
  @State feedback: string = '';
  @State feedbackSuccess: boolean = true;
  private service: MockService = MockService.getInstance();
  private listener: MockListener = (snapshot: MockSnapshot) => {
    this.snapshot = snapshot;
  };

  aboutToAppear(): void {
    this.service.subscribe(this.listener);
    this.service.initialize().then(() => {
      this.snapshot = this.service.getSnapshot();
      this.loading = false;
    });
  }

  aboutToDisappear(): void {
    this.service.unsubscribe(this.listener);
  }

  private statusColor(): string {
    return this.snapshot.summary.environmentOk ? AppColors.success : AppColors.danger;
  }

  private statusSoft(): string {
    return this.snapshot.summary.environmentOk ? AppColors.successSoft : AppColors.dangerSoft;
  }

  private statusLabel(): string {
    return this.snapshot.summary.environmentOk ? '环境达标' : '环境异常';
  }

  private issueText(): string {
    const issues: string[] = [];
    if (this.snapshot.environment.temperature < 10 || this.snapshot.environment.temperature > 30) {
      issues.push('温度');
    }
    if (this.snapshot.environment.humidity < 30 || this.snapshot.environment.humidity > 70) {
      issues.push('湿度');
    }
    if (this.snapshot.environment.oxygen < 19.5 || this.snapshot.environment.oxygen > 22) {
      issues.push('氧气浓度');
    }
    if (this.snapshot.environment.co2 > 1200) {
      issues.push('二氧化碳');
    }
    if (this.snapshot.environment.soilMoisture < 30 || this.snapshot.environment.soilMoisture > 80) {
      issues.push('土壤湿度');
    }
    return issues.length > 0 ? `${issues.join('、')}超出安全范围` : '所有环境指标处于安全范围';
  }

  private environmentDevices(): Device[] {
    const result: Device[] = [];
    for (const device of this.snapshot.devices) {
      if (device.type === DeviceType.AIR_CIRCULATOR ||
        device.type === DeviceType.REFRIGERATOR ||
        device.type === DeviceType.HEATER ||
        device.type === DeviceType.HYDROPONICS) {
        result.push(device);
      }
    }
    return result;
  }

  private applyPreset(preset: EnvironmentPreset): void {
    this.service.applyEnvironmentPreset(preset).then((result: ActionResult) => {
      this.feedback = result.message;
      this.feedbackSuccess = result.success;
      if (result.success) {
        this.activePreset = preset;
      }
    });
  }

  private onRefresh(): void {
    if (this.refreshing) {
      return;
    }
    this.refreshing = true;
    this.service.refresh().then((result: ActionResult) => {
      this.feedback = result.message;
      this.feedbackSuccess = result.success;
      this.snapshot = this.service.getSnapshot();
      this.refreshing = false;
    });
  }

  private onToggle(device: Device, enabled: boolean): void {
    this.service.toggleDevice(device.id).then((result: ActionResult) => {
      this.feedback = result.message;
      this.feedbackSuccess = result.success;
    });
  }

  @Builder
  scoreCard() {
    Column({ space: AppSpacing.md }) {
      Row() {
        Column({ space: 2 }) {
          Text('环境评分')
            .fontSize(AppTypography.caption)
            .fontColor(AppColors.textSecondary)
          Text('LIFE SUPPORT SCORE')
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
            .letterSpacing(1)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        StatusPill({
          label: this.statusLabel(),
          toneColor: this.statusColor(),
          toneBackground: this.statusSoft()
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: AppSpacing.sm }) {
        Text(Formatter.number(this.snapshot.statistics.environmentScore, 1))
          .fontSize(44)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.statusColor())
        Text('/ 100')
          .fontSize(AppTypography.caption)
          .fontColor(AppColors.textMuted)
          .margin({ top: 22 })
      }
      .alignItems(VerticalAlign.Top)

      ProgressBar({
        progress: this.snapshot.statistics.environmentScore / 100,
        color: this.statusColor(),
        barHeight: 8
      })

      Text(this.issueText())
        .fontSize(AppTypography.micro)
        .fontColor(this.snapshot.summary.environmentOk ? AppColors.textSecondary : AppColors.danger)

      Row() {
        Text(`仿真周期 ${this.snapshot.simulation.tickCount}`)
          .fontSize(AppTypography.micro)
          .fontColor(AppColors.textMuted)
        Blank()
        Text(`累计 ${Formatter.hours(this.snapshot.simulation.simulatedHours)}`)
          .fontSize(AppTypography.micro)
          .fontColor(AppColors.textMuted)
      }
      .width('100%')
    }
    .width('100%')
    .padding(AppSpacing.xl)
    .backgroundColor(AppColors.surfaceRaised)
    .borderRadius(AppRadius.xl)
    .border({ width: 1, color: AppColors.primaryGlow })
  }

  @Builder
  alertBanner() {
    if (!this.snapshot.summary.environmentOk) {
      Row({ space: AppSpacing.md }) {
        Text('!')
          .width(28)
          .height(28)
          .textAlign(TextAlign.Center)
          .fontSize(AppTypography.body)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.danger)
          .backgroundColor(AppColors.dangerSoft)
          .borderRadius(14)
        Column({ space: 2 }) {
          Text('生命维持系统异常')
            .fontSize(AppTypography.body)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.danger)
          Text(this.issueText())
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textSecondary)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')
      .padding(AppSpacing.md)
      .backgroundColor(AppColors.dangerSoft)
      .borderRadius(AppRadius.md)
      .border({ width: 1, color: AppColors.danger })
    }
  }

  @Builder
  metricCell(label: string, value: string, hint: string, color: string) {
    Column({ space: 3 }) {
      Text(label)
        .fontSize(AppTypography.micro)
        .fontColor(AppColors.textMuted)
      Text(value)
        .fontSize(AppTypography.section)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
      Text(hint)
        .fontSize(9)
        .fontColor(AppColors.textMuted)
        .maxLines(1)
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
    .padding(AppSpacing.md)
    .backgroundColor(AppColors.surface)
    .borderRadius(AppRadius.md)
    .border({ width: 1, color: AppColors.border })
  }

  @Builder
  metricGrid() {
    Column({ space: AppSpacing.sm }) {
      Row({ space: AppSpacing.sm }) {
        this.metricCell(
          '温度',
          Formatter.temperature(this.snapshot.environment.temperature),
          '安全范围 10 - 30°C',
          this.snapshot.environment.temperature >= 10 && this.snapshot.environment.temperature <= 30
            ? AppColors.textPrimary : AppColors.danger
        )
        this.metricCell(
          '湿度',
          Formatter.humidity(this.snapshot.environment.humidity),
          '安全范围 30 - 70%',
          this.snapshot.environment.humidity >= 30 && this.snapshot.environment.humidity <= 70
            ? AppColors.textPrimary : AppColors.danger
        )
      }
      .width('100%')

      Row({ space: AppSpacing.sm }) {
        this.metricCell(
          '氧气浓度',
          Formatter.oxygen(this.snapshot.environment.oxygen),
          '安全范围 19.5 - 22%',
          this.snapshot.environment.oxygen >= 19.5 && this.snapshot.environment.oxygen <= 22
            ? AppColors.textPrimary : AppColors.danger
        )
        this.metricCell(
          '二氧化碳',
          Formatter.co2(this.snapshot.environment.co2),
          '安全上限 1200 ppm',
          this.snapshot.environment.co2 <= 1200 ? AppColors.textPrimary : AppColors.danger
        )
      }
      .width('100%')

      Row({ space: AppSpacing.sm }) {
        this.metricCell(
          '土壤湿度',
          Formatter.soilMoisture(this.snapshot.environment.soilMoisture),
          '水培适生 30 - 80%',
          this.snapshot.environment.soilMoisture >= 30 && this.snapshot.environment.soilMoisture <= 80
            ? AppColors.textPrimary : AppColors.danger
        )
        this.metricCell(
          '采样时间',
          Formatter.timeAgo(this.snapshot.environment.updatedAt),
          '传感器阵列同步',
          AppColors.textPrimary
        )
      }
      .width('100%')
    }
    .width('100%')
  }

  @Builder
  presetsCard() {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({
        title: '环境场景',
        subtitle: '模拟不同舱内条件，验证联动响应'
      })

      AppCard() {
        Column({ space: AppSpacing.md }) {
          Scroll() {
            Row({ space: AppSpacing.sm }) {
              SelectorChip({
                label: '标准环境',
                selected: this.activePreset === EnvironmentPreset.NORMAL,
                onSelect: () => this.applyPreset(EnvironmentPreset.NORMAL)
              })
              SelectorChip({
                label: '高温环境',
                selected: this.activePreset === EnvironmentPreset.HEAT,
                onSelect: () => this.applyPreset(EnvironmentPreset.HEAT)
              })
              SelectorChip({
                label: '低氧环境',
                selected: this.activePreset === EnvironmentPreset.LOW_OXYGEN,
                onSelect: () => this.applyPreset(EnvironmentPreset.LOW_OXYGEN)
              })
              SelectorChip({
                label: '高湿环境',
                selected: this.activePreset === EnvironmentPreset.HUMID,
                onSelect: () => this.applyPreset(EnvironmentPreset.HUMID)
              })
            }
          }
          .width('100%')
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)

          Text('切换场景会立即更新传感器读数；后续仿真周期将根据设备与环境继续演化，并自动记录异常。')
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
            .lineHeight(17)
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  @Builder
  linkedDeviceRow(device: Device) {
    Row({ space: AppSpacing.md }) {
      Column({ space: 2 }) {
        Text(device.name)
          .fontSize(AppTypography.body)
          .fontColor(AppColors.textPrimary)
        Text(Formatter.deviceStatusLabel(device.status))
          .fontSize(AppTypography.micro)
          .fontColor(StatusPalette.deviceColor(device.status))
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Toggle({ type: ToggleType.Switch, isOn: device.enabled })
        .selectedColor(AppColors.primary)
        .enabled(device.status !== DeviceStatus.FAULT)
        .onChange((isOn: boolean) => this.onToggle(device, isOn))
    }
    .width('100%')
    .padding({ top: AppSpacing.sm, bottom: AppSpacing.sm })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  linkedDevicesCard() {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({
        title: '环境联动设备',
        subtitle: '空调、冷藏、供暖与水培系统'
      })

      AppCard() {
        Column({ space: AppSpacing.xs }) {
          ForEach(this.environmentDevices(), (device: Device, index: number) => {
            this.linkedDeviceRow(device)
            if (index < this.environmentDevices().length - 1) {
              Divider()
                .color(AppColors.border)
            }
          }, (device: Device) => device.id)
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  build() {
    Scroll() {
      Column({ space: AppSpacing.lg }) {
        PageHeader({
          eyebrow: 'ARK // ENVIRONMENT',
          title: '环境监测',
          subtitle: '舱内温度、空气、湿度与土壤状态实时采样',
          actionLabel: this.refreshing ? '推进中' : '推进周期',
          onAction: () => this.onRefresh()
        })

        if (this.loading) {
          LoadingState({ message: '正在校准环境传感器' })
        } else {
          FeedbackBanner({
            message: this.feedback,
            success: this.feedbackSuccess,
            onDismiss: () => this.feedback = ''
          })
          this.alertBanner()
          this.scoreCard()
          this.metricGrid()
          this.presetsCard()
          this.linkedDevicesCard()
        }
      }
      .width('100%')
      .padding({
        left: AppSpacing.page,
        right: AppSpacing.page,
        top: AppSpacing.lg,
        bottom: AppSpacing.xxl
      })
      .alignItems(HorizontalAlign.Start)
    }
    .width('100%')
    .height('100%')
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .backgroundColor(AppColors.background)
  }
}
