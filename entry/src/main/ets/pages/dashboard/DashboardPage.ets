import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';
import { StatusPalette } from '../../common/constants/StatusPalette';
import { ActionTile } from '../../components/common/ActionTile';
import { AppCard } from '../../components/common/AppCard';
import { EmptyState } from '../../components/common/EmptyState';
import { FeedbackBanner } from '../../components/common/FeedbackBanner';
import { LoadingState } from '../../components/common/LoadingState';
import { PageHeader } from '../../components/common/PageHeader';
import { ProgressBar } from '../../components/common/ProgressBar';
import { SectionHeader } from '../../components/common/SectionHeader';
import { StatTile } from '../../components/common/StatTile';
import { StatusPill } from '../../components/common/StatusPill';
import { DashboardAlert, ResourceStatus } from '../../models/DashboardSummary';
import { ModuleKey } from '../../models/NavItem';
import { ActionResult, MockListener, MockSnapshot } from '../../models/MockSnapshot';
import { MockService } from '../../services/MockService';
import { Formatter } from '../../utils/Formatter';

@Component
export struct DashboardPage {
  onNavigate: (key: ModuleKey) => void = () => {
  };
  @State snapshot: MockSnapshot = MockService.getInstance().getSnapshot();
  @State loading: boolean = true;
  @State refreshing: boolean = false;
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

  private levelColor(): string {
    return StatusPalette.survivalColor(this.snapshot.summary.level);
  }

  private levelSoft(): string {
    return StatusPalette.survivalSoft(this.snapshot.summary.level);
  }

  private riskColor(): string {
    return StatusPalette.riskColor(this.snapshot.survival.riskLevel);
  }

  private riskSoft(): string {
    return StatusPalette.riskSoft(this.snapshot.survival.riskLevel);
  }

  private riskHint(): string {
    if (this.snapshot.survival.riskReasons.length === 0) {
      return '关键指标处于安全范围';
    }
    return this.snapshot.survival.riskReasons.join(' · ');
  }

  private netPowerText(): string {
    const value: number = this.snapshot.summary.netPowerKw;
    const prefix: string = value > 0 ? '+' : '';
    return `${prefix}${Formatter.number(value, 2)}`;
  }

  private resourceValue(status: ResourceStatus): string {
    return `${Formatter.number(status.value, 1)} / ${Formatter.number(status.capacity, 1)} ${status.unit}`;
  }

  private environmentLabel(): string {
    return this.snapshot.summary.environmentOk ? '环境达标' : '环境异常';
  }

  private environmentColor(): string {
    return this.snapshot.summary.environmentOk ? AppColors.success : AppColors.danger;
  }

  private environmentSoft(): string {
    return this.snapshot.summary.environmentOk ? AppColors.successSoft : AppColors.dangerSoft;
  }

  private alertSummary(): string {
    const count: number = this.snapshot.summary.alerts.length;
    return count > 0 ? `${count} 项待关注` : '全部正常';
  }

  private factorColor(value: number): string {
    if (value < 50) {
      return AppColors.danger;
    }
    if (value < 75) {
      return AppColors.warning;
    }
    return AppColors.success;
  }

  @Builder
  survivalFactor(label: string, value: number) {
    Column({ space: 2 }) {
      Text(label)
        .fontSize(9)
        .fontColor(AppColors.textMuted)
      Text(Formatter.number(value, 0))
        .fontSize(AppTypography.caption)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.factorColor(value))
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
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

  @Builder
  heroCard() {
    Column({ space: AppSpacing.md }) {
      Row() {
        Column({ space: 2 }) {
          Text('生存指数')
            .fontSize(AppTypography.caption)
            .fontColor(AppColors.textSecondary)
          Text('SURVIVAL INDEX')
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
            .letterSpacing(1.1)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        StatusPill({
          label: this.snapshot.summary.levelLabel,
          toneColor: this.levelColor(),
          toneBackground: this.levelSoft()
        })
        StatusPill({
          label: this.snapshot.survival.riskLabel,
          toneColor: this.riskColor(),
          toneBackground: this.riskSoft()
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: AppSpacing.sm }) {
        Text(Formatter.number(this.snapshot.summary.survivalIndex, 1))
          .fontSize(48)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.levelColor())
        Text('/ 100')
          .fontSize(AppTypography.caption)
          .fontColor(AppColors.textMuted)
          .margin({ top: 24 })
      }
      .alignItems(VerticalAlign.Top)

      ProgressBar({
        progress: this.snapshot.summary.survivalIndex / 100,
        color: this.levelColor(),
        barHeight: 8
      })

      Row({ space: AppSpacing.sm }) {
        this.survivalFactor('资源', this.snapshot.survival.resourceScore)
        this.survivalFactor('环境', this.snapshot.survival.environmentScore)
        this.survivalFactor('设备', this.snapshot.survival.deviceScore)
        this.survivalFactor('防护', this.snapshot.survival.protectionScore)
      }
      .width('100%')

      Text(`风险：${this.riskHint()}`)
        .fontSize(AppTypography.micro)
        .fontColor(this.snapshot.survival.riskReasons.length > 0 ? AppColors.warning : AppColors.success)
        .lineHeight(17)
        .width('100%')

      if (this.snapshot.survival.degradationReasons.length > 0) {
        Text(`降级规则生效：${this.snapshot.survival.degradationReasons[0]}`)
          .fontSize(AppTypography.micro)
          .fontColor(AppColors.danger)
          .width('100%')
      }

      Row() {
        Text(`净功率 ${this.netPowerText()} kW`)
          .fontSize(AppTypography.micro)
          .fontColor(AppColors.textSecondary)
        Blank()
        Text(`更新于 ${Formatter.timeAgo(this.snapshot.updatedAt)}`)
          .fontSize(AppTypography.micro)
          .fontColor(AppColors.textMuted)
      }
      .width('100%')

      Row() {
        Text(this.snapshot.simulation.running ? '仿真运行中' : '仿真已暂停')
          .fontSize(AppTypography.micro)
          .fontColor(this.snapshot.simulation.running ? AppColors.success : AppColors.warning)
        Blank()
        Text(`周期 ${this.snapshot.simulation.tickCount} · 累计 ${Formatter.hours(this.snapshot.simulation.simulatedHours)}`)
          .fontSize(AppTypography.micro)
          .fontColor(AppColors.textMuted)
      }
      .width('100%')

      if (this.snapshot.simulation.lastError.length > 0) {
        Text(`仿真异常：${this.snapshot.simulation.lastError}`)
          .fontSize(AppTypography.micro)
          .fontColor(AppColors.danger)
          .width('100%')
      }
    }
    .width('100%')
    .padding(AppSpacing.xl)
    .backgroundColor(AppColors.surfaceRaised)
    .borderRadius(AppRadius.xl)
    .border({ width: 1, color: AppColors.primaryGlow })
  }

  @Builder
  metricRow() {
    Row({ space: AppSpacing.sm }) {
      Column() {
        StatTile({
          label: '在线设备',
          value: `${this.snapshot.summary.runningDevices}`,
          unit: `/ ${this.snapshot.summary.totalDevices}`,
          hint: '设备联动运行',
          accentColor: AppColors.primary
        })
      }
      .layoutWeight(1)

      Column() {
        StatTile({
          label: '净功率',
          value: this.netPowerText(),
          unit: 'kW',
          hint: '实时输出结余',
          accentColor: this.snapshot.summary.netPowerKw >= 0 ? AppColors.accent : AppColors.danger
        })
      }
      .layoutWeight(1)

      Column() {
        StatTile({
          label: '活动事件',
          value: `${this.snapshot.summary.activeEvents}`,
          unit: '起',
          hint: this.alertSummary(),
          accentColor: this.snapshot.summary.activeEvents > 0 ? AppColors.warning : AppColors.success
        })
      }
      .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  quickActions() {
    Row({ space: AppSpacing.sm }) {
      Column() {
        ActionTile({
          glyph: '自',
          title: '自动化',
          subtitle: '规则联动',
          accentColor: AppColors.primary,
          onPress: () => this.onNavigate(ModuleKey.AUTOMATION)
        })
      }
      .layoutWeight(1)

      Column() {
        ActionTile({
          glyph: '警',
          title: '事件中心',
          subtitle: '告警处置',
          accentColor: AppColors.warning,
          onPress: () => this.onNavigate(ModuleKey.EVENTS)
        })
      }
      .layoutWeight(1)

      Column() {
        ActionTile({
          glyph: '统',
          title: '数据统计',
          subtitle: '趋势分析',
          accentColor: AppColors.accent,
          onPress: () => this.onNavigate(ModuleKey.STATISTICS)
        })
      }
      .layoutWeight(1)

      Column() {
        ActionTile({
          glyph: '诊',
          title: '诊断',
          subtitle: '故障与日志',
          accentColor: AppColors.danger,
          onPress: () => this.onNavigate(ModuleKey.DIAGNOSTICS)
        })
      }
      .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  resourceRow(status: ResourceStatus) {
    Column({ space: 6 }) {
      Row() {
        Text(status.label)
          .fontSize(AppTypography.body)
          .fontColor(AppColors.textPrimary)
          .layoutWeight(1)
        Text(this.resourceValue(status))
          .fontSize(AppTypography.micro)
          .fontColor(AppColors.textSecondary)
      }
      .width('100%')

      ProgressBar({
        progress: status.ratio,
        color: StatusPalette.resourceColor(status.ratio),
        barHeight: 5
      })

      Row() {
        Text(Formatter.sustain(status.sustainHours))
          .fontSize(9)
          .fontColor(status.sustainHours >= 0 && status.sustainHours <= 24
            ? AppColors.warning : AppColors.textMuted)
        Blank()
        if (Math.abs(status.netRate) > 0.0001) {
          Text(`${status.netRate > 0 ? '+' : ''}${Formatter.number(status.netRate, 2)} / h`)
            .fontSize(9)
            .fontColor(status.netRate >= 0 ? AppColors.success : AppColors.warning)
        }
      }
      .width('100%')
    }
    .width('100%')
    .padding({ top: 4, bottom: 4 })
  }

  @Builder
  resourcesCard() {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({
        title: '资源储备',
        subtitle: '关键生存物资余量',
        actionLabel: '资源管理',
        onAction: () => this.onNavigate(ModuleKey.RESOURCES)
      })

      AppCard() {
        Column({ space: AppSpacing.xs }) {
          ForEach(this.snapshot.resourceStatuses, (status: ResourceStatus) => {
            this.resourceRow(status)
          }, (status: ResourceStatus) => status.metric)
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  @Builder
  envCell(label: string, value: string, hint: string, color: string) {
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
    .backgroundColor(AppColors.surfaceRaised)
    .borderRadius(AppRadius.md)
  }

  @Builder
  environmentCard() {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({
        title: '环境监测',
        subtitle: '舱内生命维持指标',
        actionLabel: '查看详情',
        onAction: () => this.onNavigate(ModuleKey.ENVIRONMENT)
      })

      AppCard() {
        Column({ space: AppSpacing.md }) {
          Row() {
            Text('生命维持系统')
              .fontSize(AppTypography.body)
              .fontColor(AppColors.textPrimary)
              .layoutWeight(1)
            StatusPill({
              label: this.environmentLabel(),
              toneColor: this.environmentColor(),
              toneBackground: this.environmentSoft()
            })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Row({ space: AppSpacing.sm }) {
            this.envCell(
              '温度',
              Formatter.temperature(this.snapshot.environment.temperature),
              '目标 10 - 30°C',
              AppColors.textPrimary
            )
            this.envCell(
              '湿度',
              Formatter.humidity(this.snapshot.environment.humidity),
              '目标 30 - 70%',
              AppColors.textPrimary
            )
          }
          .width('100%')

          Row({ space: AppSpacing.sm }) {
            this.envCell(
              '氧气',
              Formatter.oxygen(this.snapshot.environment.oxygen),
              '安全 19.5 - 22%',
              this.snapshot.environment.oxygen < 19.5 ? AppColors.danger : AppColors.success
            )
            this.envCell(
              '二氧化碳',
              Formatter.co2(this.snapshot.environment.co2),
              '上限 1200 ppm',
              this.snapshot.environment.co2 > 1200 ? AppColors.danger : AppColors.textPrimary
            )
          }
          .width('100%')
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  @Builder
  deviceCountCell(label: string, value: number, color: string) {
    Column({ space: 3 }) {
      Text(`${value}`)
        .fontSize(AppTypography.title)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
      Text(label)
        .fontSize(AppTypography.micro)
        .fontColor(AppColors.textMuted)
    }
    .alignItems(HorizontalAlign.Start)
    .layoutWeight(1)
  }

  @Builder
  devicesCard() {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({
        title: '设备状态',
        subtitle: `${this.snapshot.summary.totalDevices} 台设备已接入`,
        actionLabel: '设备中心',
        onAction: () => this.onNavigate(ModuleKey.DEVICES)
      })

      AppCard() {
        Column({ space: AppSpacing.md }) {
          Row() {
            this.deviceCountCell('运行中', this.snapshot.statistics.runningDevices, AppColors.success)
            this.deviceCountCell('待机', this.snapshot.statistics.idleDevices, AppColors.textSecondary)
            this.deviceCountCell('故障', this.snapshot.statistics.faultDevices, AppColors.danger)
          }
          .width('100%')

          Divider()
            .color(AppColors.border)

          Row() {
            Text('平均健康度')
              .fontSize(AppTypography.caption)
              .fontColor(AppColors.textSecondary)
              .layoutWeight(1)
            Text(`${Formatter.number(this.snapshot.statistics.averageHealth, 1)}%`)
              .fontSize(AppTypography.caption)
              .fontColor(StatusPalette.healthColor(this.snapshot.statistics.averageHealth))
          }
          .width('100%')

          ProgressBar({
            progress: this.snapshot.statistics.averageHealth / 100,
            color: StatusPalette.healthColor(this.snapshot.statistics.averageHealth),
            barHeight: 5
          })
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  @Builder
  alertRow(alert: DashboardAlert) {
    Row({ space: AppSpacing.md }) {
      Column()
        .width(3)
        .height(36)
        .backgroundColor(StatusPalette.severityColor(alert.severity))
        .borderRadius(2)

      Column({ space: 2 }) {
        Text(alert.title)
          .fontSize(AppTypography.body)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.textPrimary)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(alert.detail)
          .fontSize(AppTypography.micro)
          .fontColor(AppColors.textMuted)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Text(Formatter.eventSeverityLabel(alert.severity))
        .fontSize(9)
        .fontColor(StatusPalette.severityColor(alert.severity))
    }
    .width('100%')
    .padding({ top: 5, bottom: 5 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  alertsCard() {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({
        title: '异常与事件',
        subtitle: this.alertSummary(),
        actionLabel: '事件中心',
        onAction: () => this.onNavigate(ModuleKey.EVENTS)
      })

      AppCard() {
        if (this.snapshot.summary.alerts.length === 0) {
          EmptyState({
            glyph: '✓',
            title: '运行平稳',
            message: '当前没有需要立即处理的异常'
          })
        } else {
          Column({ space: AppSpacing.xs }) {
            ForEach(this.snapshot.summary.alerts, (alert: DashboardAlert, index: number) => {
              this.alertRow(alert)
              if (index < this.snapshot.summary.alerts.length - 1) {
                Divider()
                  .color(AppColors.border)
              }
            }, (alert: DashboardAlert, index: number) => `${alert.title}-${index}`)
          }
          .width('100%')
        }
      }
    }
    .width('100%')
  }

  build() {
    Scroll() {
      Column({ space: AppSpacing.lg }) {
        PageHeader({
          eyebrow: 'ARK // OVERVIEW',
          title: '基地总览',
          subtitle: `${this.snapshot.baseConfig.baseName} · 实时态势与关键指标`,
          actionLabel: this.refreshing ? '推进中' : '推进周期',
          onAction: () => this.onRefresh()
        })

        if (this.loading) {
          LoadingState({ message: '正在接入基地控制网络' })
        } else {
          FeedbackBanner({
            message: this.feedback,
            success: this.feedbackSuccess,
            onDismiss: () => this.feedback = ''
          })
          this.heroCard()
          this.metricRow()
          this.quickActions()
          this.resourcesCard()
          this.environmentCard()
          this.devicesCard()
          this.alertsCard()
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
