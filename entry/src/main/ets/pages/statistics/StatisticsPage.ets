import { AppColors, AppSpacing, AppTypography } from '../../common/constants/AppTheme';
import { StatusPalette } from '../../common/constants/StatusPalette';
import { AppCard } from '../../components/common/AppCard';
import { FeedbackBanner } from '../../components/common/FeedbackBanner';
import { LoadingState } from '../../components/common/LoadingState';
import { PageHeader } from '../../components/common/PageHeader';
import { ProgressBar } from '../../components/common/ProgressBar';
import { SectionHeader } from '../../components/common/SectionHeader';
import { StatTile } from '../../components/common/StatTile';
import { ActionResult, MockListener, MockSnapshot } from '../../models/MockSnapshot';
import { TrendPoint } from '../../models/StatisticsSummary';
import { MockService } from '../../services/MockService';
import { Formatter } from '../../utils/Formatter';

@Component
export struct StatisticsPage {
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

  private barHeight(value: number): number {
    return 8 + Math.max(0, Math.min(100, value)) * 0.66;
  }

  private ratioText(value: number): string {
    return `${Formatter.number(value * 100, 0)}%`;
  }

  private energyProduced(): string {
    const energy = this.snapshot.latestEnergy;
    return energy === null ? '--' : Formatter.number(energy.producedKwh, 2);
  }

  private energyConsumed(): string {
    const energy = this.snapshot.latestEnergy;
    return energy === null ? '--' : Formatter.number(energy.consumedKwh, 2);
  }

  private energyNet(): string {
    const energy = this.snapshot.latestEnergy;
    if (energy === null) {
      return '--';
    }
    const prefix: string = energy.netKwh > 0 ? '+' : '';
    return `${prefix}${Formatter.number(energy.netKwh, 2)}`;
  }

  private energyNetColor(): string {
    const energy = this.snapshot.latestEnergy;
    if (energy === null) {
      return AppColors.textMuted;
    }
    return energy.netKwh >= 0 ? AppColors.success : AppColors.warning;
  }

  @Builder
  metricGrid() {
    Column({ space: AppSpacing.sm }) {
      Row({ space: AppSpacing.sm }) {
        Column() {
          StatTile({
            label: '生存指数',
            value: Formatter.number(this.snapshot.summary.survivalIndex, 1),
            unit: '/ 100',
            hint: this.snapshot.summary.levelLabel,
            accentColor: StatusPalette.survivalColor(this.snapshot.summary.level)
          })
        }
        .layoutWeight(1)

        Column() {
          StatTile({
            label: '平均健康度',
            value: Formatter.number(this.snapshot.statistics.averageHealth, 1),
            unit: '%',
            hint: '全部接入设备',
            accentColor: StatusPalette.healthColor(this.snapshot.statistics.averageHealth)
          })
        }
        .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Row({ space: AppSpacing.sm }) {
        Column() {
          StatTile({
            label: '平均储备率',
            value: Formatter.number(this.snapshot.statistics.averageResourceRatio, 1),
            unit: '%',
            hint: '四类关键资源',
            accentColor: StatusPalette.resourceColor(this.snapshot.statistics.averageResourceRatio / 100)
          })
        }
        .layoutWeight(1)

        Column() {
          StatTile({
            label: '环境评分',
            value: Formatter.number(this.snapshot.statistics.environmentScore, 1),
            unit: '/ 100',
            hint: this.snapshot.summary.environmentOk ? '生命维持达标' : '存在环境异常',
            accentColor: this.snapshot.summary.environmentOk ? AppColors.success : AppColors.danger
          })
        }
        .layoutWeight(1)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)
    }
    .width('100%')
  }

  @Builder
  distributionRow(label: string, count: number, ratio: number, color: string) {
    Column({ space: 5 }) {
      Row() {
        Text(label)
          .fontSize(AppTypography.caption)
          .fontColor(AppColors.textSecondary)
          .layoutWeight(1)
        Text(`${count} 台 · ${this.ratioText(ratio)}`)
          .fontSize(AppTypography.micro)
          .fontColor(color)
      }
      .width('100%')

      ProgressBar({
        progress: ratio,
        color: color,
        barHeight: 5
      })
    }
    .width('100%')
  }

  @Builder
  distributionCard() {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({
        title: '设备分布',
        subtitle: '运行、待机与故障设备占比'
      })

      AppCard() {
        Column({ space: AppSpacing.md }) {
          this.distributionRow(
            '运行中',
            this.snapshot.statistics.runningDevices,
            this.snapshot.statistics.runningRatio,
            AppColors.success
          )
          this.distributionRow(
            '待机',
            this.snapshot.statistics.idleDevices,
            this.snapshot.statistics.idleRatio,
            AppColors.textSecondary
          )
          this.distributionRow(
            '故障',
            this.snapshot.statistics.faultDevices,
            this.snapshot.statistics.faultRatio,
            AppColors.danger
          )

          Divider()
            .color(AppColors.border)

          Row() {
            Column({ space: 3 }) {
              Text(`${this.snapshot.statistics.activeRules} / ${this.snapshot.statistics.totalRules}`)
                .fontSize(AppTypography.section)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppColors.primary)
              Text('启用规则')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Column({ space: 3 }) {
              Text(`${this.snapshot.statistics.activeEvents}`)
                .fontSize(AppTypography.section)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppColors.warning)
              Text('处理中事件')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Column({ space: 3 }) {
              Text(`${this.snapshot.statistics.resolvedEvents}`)
                .fontSize(AppTypography.section)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppColors.success)
              Text('已处理事件')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  @Builder
  trendBarGroup(point: TrendPoint) {
    Column({ space: AppSpacing.xs }) {
      Row({ space: 2 }) {
        Column()
          .width(6)
          .height(this.barHeight(point.survival))
          .backgroundColor(AppColors.primary)
          .borderRadius(3)
        Column()
          .width(6)
          .height(this.barHeight(point.power))
          .backgroundColor(AppColors.accent)
          .borderRadius(3)
        Column()
          .width(6)
          .height(this.barHeight(point.water))
          .backgroundColor(AppColors.success)
          .borderRadius(3)
      }
      .height(76)
      .alignItems(VerticalAlign.Bottom)

      Text(point.label)
        .fontSize(9)
        .fontColor(point.label === '今日' ? AppColors.primary : AppColors.textMuted)
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  energyCard() {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({
        title: '能耗记录',
        subtitle: '最近一个仿真周期'
      })

      AppCard() {
        Column({ space: AppSpacing.md }) {
          Row() {
            Column({ space: 2 }) {
              Text('发电量')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
              Text(`${this.energyProduced()} kWh`)
                .fontSize(AppTypography.section)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppColors.success)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Column({ space: 2 }) {
              Text('耗电量')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
              Text(`${this.energyConsumed()} kWh`)
                .fontSize(AppTypography.section)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppColors.warning)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Column({ space: 2 }) {
              Text('净变化')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
              Text(`${this.energyNet()} kWh`)
                .fontSize(AppTypography.section)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.energyNetColor())
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')

          Divider()
            .color(AppColors.border)

          Row() {
            Text(`电池余量 ${Formatter.number(this.snapshot.resources.power, 1)} kWh`)
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textSecondary)
            Blank()
            Text(`记录于 ${Formatter.timeAgo(this.snapshot.resources.updatedAt)}`)
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
          }
          .width('100%')

          Text('每个仿真周期都会写入一条能耗记录；完整记录保存在本地数据库。')
            .fontSize(9)
            .fontColor(AppColors.textMuted)
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  @Builder
  trendCard() {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({
        title: '七日趋势',
        subtitle: '生存指数 / 电力 / 水源'
      })

      AppCard() {
        Column({ space: AppSpacing.md }) {
          Row({ space: AppSpacing.lg }) {
            Row({ space: AppSpacing.xs }) {
              Circle({ width: 6, height: 6 }).fill(AppColors.primary)
              Text('生存')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
            }
            Row({ space: AppSpacing.xs }) {
              Circle({ width: 6, height: 6 }).fill(AppColors.accent)
              Text('电力')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
            }
            Row({ space: AppSpacing.xs }) {
              Circle({ width: 6, height: 6 }).fill(AppColors.success)
              Text('水源')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
            }
          }
          .width('100%')

          Row() {
            ForEach(this.snapshot.trend, (point: TrendPoint) => {
              this.trendBarGroup(point)
            }, (point: TrendPoint) => point.label)
          }
          .width('100%')
          .alignItems(VerticalAlign.Bottom)

          Text('趋势由当前仿真状态与历史资源水平生成，用于展示统计视图。')
            .fontSize(9)
            .fontColor(AppColors.textMuted)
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
          eyebrow: 'ARK // STATISTICS',
          title: '数据统计',
          subtitle: '基地运行效率、设备健康与资源趋势',
          actionLabel: this.refreshing ? '推进中' : '推进周期',
          onAction: () => this.onRefresh()
        })

        if (this.loading) {
          LoadingState({ message: '正在汇总运行数据' })
        } else {
          FeedbackBanner({
            message: this.feedback,
            success: this.feedbackSuccess,
            onDismiss: () => this.feedback = ''
          })
          this.metricGrid()
          this.distributionCard()
          this.energyCard()
          this.trendCard()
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
