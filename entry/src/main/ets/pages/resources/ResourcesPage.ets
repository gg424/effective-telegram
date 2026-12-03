import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';
import { StatusPalette } from '../../common/constants/StatusPalette';
import { AppCard } from '../../components/common/AppCard';
import { EmptyState } from '../../components/common/EmptyState';
import { FeedbackBanner } from '../../components/common/FeedbackBanner';
import { LoadingState } from '../../components/common/LoadingState';
import { PageHeader } from '../../components/common/PageHeader';
import { ProgressBar } from '../../components/common/ProgressBar';
import { StatusPill } from '../../components/common/StatusPill';
import { ResourceStatus } from '../../models/DashboardSummary';
import { ActionResult, MockListener, MockSnapshot } from '../../models/MockSnapshot';
import { MockService } from '../../services/MockService';
import { Formatter } from '../../utils/Formatter';

@Component
export struct ResourcesPage {
  @State snapshot: MockSnapshot = MockService.getInstance().getSnapshot();
  @State loading: boolean = true;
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

  private resourceValue(status: ResourceStatus): string {
    return `${Formatter.number(status.value, 1)} / ${Formatter.number(status.capacity, 1)} ${status.unit}`;
  }

  private resourceHint(metric: string): string {
    if (metric === 'power') {
      return '为全部基地设备提供运行能源';
    }
    if (metric === 'water') {
      return '饮用、清洁与水培循环用水';
    }
    if (metric === 'food') {
      return '基地成员与养殖系统口粮';
    }
    if (metric === 'fuel') {
      return '发电机与应急载具燃料';
    }
    return '关键生存物资';
  }

  private restock(status: ResourceStatus, ratio: number): void {
    if (status.ratio >= 0.999) {
      this.feedback = `${status.label}储备已经补满`;
      this.feedbackSuccess = true;
      return;
    }
    const amount: number = Math.max(1, status.capacity * ratio);
    this.service.restock(status.metric, amount).then((result: ActionResult) => {
      this.feedback = result.message;
      this.feedbackSuccess = result.success;
    });
  }

  private restockAll(): void {
    this.service.restockAll().then((result: ActionResult) => {
      this.feedback = result.message;
      this.feedbackSuccess = result.success;
    });
  }

  @Builder
  overviewCard() {
    Column({ space: AppSpacing.md }) {
      Row() {
        Column({ space: 2 }) {
          Text('综合储备率')
            .fontSize(AppTypography.caption)
            .fontColor(AppColors.textSecondary)
          Text('RESOURCE INTEGRITY')
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
            .letterSpacing(1)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        StatusPill({
          label: StatusPalette.resourceLabel(this.snapshot.statistics.averageResourceRatio / 100),
          toneColor: StatusPalette.resourceColor(this.snapshot.statistics.averageResourceRatio / 100),
          toneBackground: StatusPalette.resourceSoft(this.snapshot.statistics.averageResourceRatio / 100)
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Row({ space: AppSpacing.sm }) {
        Text(Formatter.number(this.snapshot.statistics.averageResourceRatio, 1))
          .fontSize(44)
          .fontWeight(FontWeight.Bold)
          .fontColor(StatusPalette.resourceColor(this.snapshot.statistics.averageResourceRatio / 100))
        Text('%')
          .fontSize(AppTypography.section)
          .fontColor(AppColors.textMuted)
          .margin({ top: 20 })
      }
      .alignItems(VerticalAlign.Top)

      ProgressBar({
        progress: this.snapshot.statistics.averageResourceRatio / 100,
        color: StatusPalette.resourceColor(this.snapshot.statistics.averageResourceRatio / 100),
        barHeight: 8
      })

      Row() {
        Text(`最近补给 ${Formatter.timeAgo(this.snapshot.resources.updatedAt)}`)
          .fontSize(AppTypography.micro)
          .fontColor(AppColors.textMuted)
        Blank()
        Text(this.snapshot.simulation.running ? '仿真运行中' : '仿真已暂停')
          .fontSize(AppTypography.micro)
          .fontColor(this.snapshot.simulation.running ? AppColors.success : AppColors.warning)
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
  supplyButtons(status: ResourceStatus) {
    Row({ space: AppSpacing.sm }) {
      Text('+10%')
        .fontSize(AppTypography.micro)
        .fontColor(status.ratio >= 0.999 ? AppColors.textMuted : AppColors.primary)
        .padding({
          left: AppSpacing.md,
          right: AppSpacing.md,
          top: AppSpacing.sm,
          bottom: AppSpacing.sm
        })
        .backgroundColor(AppColors.primarySoft)
        .borderRadius(AppRadius.pill)
        .opacity(status.ratio >= 0.999 ? 0.45 : 1)
        .onClick(() => this.restock(status, 0.1))

      Text('+25%')
        .fontSize(AppTypography.micro)
        .fontColor(status.ratio >= 0.999 ? AppColors.textMuted : AppColors.accent)
        .padding({
          left: AppSpacing.md,
          right: AppSpacing.md,
          top: AppSpacing.sm,
          bottom: AppSpacing.sm
        })
        .backgroundColor(AppColors.accentSoft)
        .borderRadius(AppRadius.pill)
        .opacity(status.ratio >= 0.999 ? 0.45 : 1)
        .onClick(() => this.restock(status, 0.25))
    }
  }

  @Builder
  resourceCard(status: ResourceStatus) {
    AppCard() {
      Column({ space: AppSpacing.md }) {
        Row({ space: AppSpacing.md }) {
          Text(status.label.slice(0, 1))
            .width(38)
            .height(38)
            .textAlign(TextAlign.Center)
            .fontSize(AppTypography.section)
            .fontWeight(FontWeight.Bold)
            .fontColor(StatusPalette.resourceColor(status.ratio))
            .backgroundColor(StatusPalette.resourceSoft(status.ratio))
            .borderRadius(AppRadius.md)

          Column({ space: 2 }) {
            Text(status.label)
              .fontSize(AppTypography.section)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.textPrimary)
            Text(this.resourceHint(status.metric))
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          StatusPill({
            label: StatusPalette.resourceLabel(status.ratio),
            toneColor: StatusPalette.resourceColor(status.ratio),
            toneBackground: StatusPalette.resourceSoft(status.ratio)
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Row() {
          Text(this.resourceValue(status))
            .fontSize(AppTypography.caption)
            .fontColor(AppColors.textSecondary)
            .layoutWeight(1)
          Text(`${Formatter.number(status.ratio * 100, 0)}%`)
            .fontSize(AppTypography.caption)
            .fontWeight(FontWeight.Medium)
            .fontColor(StatusPalette.resourceColor(status.ratio))
        }
        .width('100%')

        ProgressBar({
          progress: status.ratio,
          color: StatusPalette.resourceColor(status.ratio),
          barHeight: 6
        })

        Row() {
          Text(Formatter.sustain(status.sustainHours))
            .fontSize(AppTypography.micro)
            .fontColor(status.sustainHours >= 0 && status.sustainHours <= 24
              ? AppColors.warning : AppColors.textMuted)
          Blank()
          Text(`净变化 ${status.netRate > 0 ? '+' : ''}${Formatter.number(status.netRate, 2)} / h`)
            .fontSize(AppTypography.micro)
            .fontColor(status.netRate >= 0 ? AppColors.success : AppColors.warning)
        }
        .width('100%')

        Row() {
          Text(status.ratio <= 0.25 ? '储备低于安全线，建议立即补给' : '储备状态可支持基地持续运行')
            .fontSize(AppTypography.micro)
            .fontColor(status.ratio <= 0.25 ? AppColors.warning : AppColors.textMuted)
            .layoutWeight(1)
          this.supplyButtons(status)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
      .width('100%')
    }
  }

  build() {
    Scroll() {
      Column({ space: AppSpacing.lg }) {
        PageHeader({
          eyebrow: 'ARK // RESOURCES',
          title: '资源管理',
          subtitle: '监控电力、水源、食物与燃料储备',
          actionLabel: '一键补满',
          onAction: () => this.restockAll()
        })

        if (this.loading) {
          LoadingState({ message: '正在盘点基地资源' })
        } else {
          FeedbackBanner({
            message: this.feedback,
            success: this.feedbackSuccess,
            onDismiss: () => this.feedback = ''
          })
          this.overviewCard()

          if (this.snapshot.resourceStatuses.length === 0) {
            AppCard() {
              EmptyState({
                title: '暂无资源数据',
                message: '资源传感器尚未返回采样结果。'
              })
            }
          } else {
            Column({ space: AppSpacing.sm }) {
              ForEach(this.snapshot.resourceStatuses, (status: ResourceStatus) => {
                this.resourceCard(status)
              }, (status: ResourceStatus) => status.metric)
            }
            .width('100%')
          }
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
