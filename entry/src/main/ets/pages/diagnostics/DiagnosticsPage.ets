import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';
import { StatusPalette } from '../../common/constants/StatusPalette';
import { AppCard } from '../../components/common/AppCard';
import { EmptyState } from '../../components/common/EmptyState';
import { LoadingState } from '../../components/common/LoadingState';
import { PageHeader } from '../../components/common/PageHeader';
import { ProgressBar } from '../../components/common/ProgressBar';
import { SectionHeader } from '../../components/common/SectionHeader';
import { StatusPill } from '../../components/common/StatusPill';
import { DeviceHistoryRecord } from '../../models/DeviceHistoryRecord';
import { DiagnosisItem } from '../../models/DiagnosisItem';
import { EventSeverity } from '../../models/Enums';
import { MockListener, MockSnapshot } from '../../models/MockSnapshot';
import { OperationLog } from '../../models/OperationLog';
import { MockService } from '../../services/MockService';
import { Formatter } from '../../utils/Formatter';

@Component
export struct DiagnosticsPage {
  @State snapshot: MockSnapshot = MockService.getInstance().getSnapshot();
  @State deviceHistory: DeviceHistoryRecord[] = [];
  @State simulationLogs: OperationLog[] = [];
  @State operationLogs: OperationLog[] = [];
  @State loading: boolean = true;
  @State refreshing: boolean = false;
  private service: MockService = MockService.getInstance();
  private listener: MockListener = (snapshot: MockSnapshot) => {
    this.snapshot = snapshot;
  };

  aboutToAppear(): void {
    this.service.subscribe(this.listener);
    this.service.initialize().then(async () => {
      this.snapshot = this.service.getSnapshot();
      await this.loadHistory();
      this.loading = false;
    });
  }

  aboutToDisappear(): void {
    this.service.unsubscribe(this.listener);
  }

  private async loadHistory(): Promise<void> {
    this.deviceHistory = await this.service.getDeviceHistory(30);
    this.simulationLogs = await this.service.getSimulationLogs(20);
    this.operationLogs = await this.service.getOperationLogs(20);
  }

  private refresh(): void {
    if (this.refreshing) {
      return;
    }
    this.refreshing = true;
    this.loadHistory().then(() => {
      this.snapshot = this.service.getSnapshot();
      this.refreshing = false;
    }).catch(() => {
      this.refreshing = false;
    });
  }

  private riskGlyph(severity: EventSeverity): string {
    if (severity === EventSeverity.CRITICAL) {
      return '危';
    }
    if (severity === EventSeverity.WARNING) {
      return '警';
    }
    return '讯';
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

  private riskText(): string {
    if (this.snapshot.survival.riskReasons.length === 0) {
      return '当前无显著风险';
    }
    return this.snapshot.survival.riskReasons.join(' · ');
  }

  @Builder
  survivalCard() {
    AppCard({ elevated: true }) {
      Column({ space: AppSpacing.md }) {
        Row() {
          Column({ space: 2 }) {
            Text('动态生存评估')
              .fontSize(AppTypography.section)
              .fontWeight(FontWeight.Bold)
              .fontColor(AppColors.textPrimary)
            Text('基于实际资源、环境、设备健康与防护状态')
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          StatusPill({
            label: this.snapshot.survival.riskLabel,
            toneColor: StatusPalette.riskColor(this.snapshot.survival.riskLevel),
            toneBackground: StatusPalette.riskSoft(this.snapshot.survival.riskLevel)
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Row({ space: AppSpacing.md }) {
          Text(Formatter.number(this.snapshot.survival.index, 1))
            .fontSize(40)
            .fontWeight(FontWeight.Bold)
            .fontColor(StatusPalette.survivalColor(this.snapshot.survival.level))
          Column({ space: 2 }) {
            Text(this.snapshot.survival.levelLabel)
              .fontSize(AppTypography.body)
              .fontColor(AppColors.textPrimary)
            Text(`基础分 ${Formatter.number(this.snapshot.survival.baseScore, 1)} · 事件扣分 ${Formatter.number(this.snapshot.survival.eventPenalty, 1)}`)
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        ProgressBar({
          progress: this.snapshot.survival.index / 100,
          color: StatusPalette.survivalColor(this.snapshot.survival.level),
          barHeight: 7
        })

        Row({ space: AppSpacing.sm }) {
          this.factorCell('资源', this.snapshot.survival.resourceScore)
          this.factorCell('环境', this.snapshot.survival.environmentScore)
          this.factorCell('设备', this.snapshot.survival.deviceScore)
          this.factorCell('防护', this.snapshot.survival.protectionScore)
        }
        .width('100%')

        Text(`风险判断：${this.riskText()}`)
          .fontSize(AppTypography.micro)
          .fontColor(this.snapshot.survival.riskReasons.length > 0 ? AppColors.warning : AppColors.success)
          .lineHeight(17)
          .width('100%')

        if (this.snapshot.survival.degradationReasons.length > 0) {
          Column({ space: 4 }) {
            ForEach(this.snapshot.survival.degradationReasons, (reason: string) => {
              Text(`降级规则：${reason}`)
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.danger)
                .width('100%')
            }, (reason: string) => reason)
          }
          .width('100%')
          .padding(AppSpacing.sm)
          .backgroundColor(AppColors.dangerSoft)
          .borderRadius(AppRadius.sm)
        }
      }
      .width('100%')
    }
  }

  @Builder
  factorCell(label: string, value: number) {
    Column({ space: 4 }) {
      Row() {
        Text(label)
          .fontSize(AppTypography.micro)
          .fontColor(AppColors.textMuted)
          .layoutWeight(1)
        Text(Formatter.number(value, 1))
          .fontSize(AppTypography.micro)
          .fontColor(this.factorColor(value))
      }
      .width('100%')
      ProgressBar({
        progress: value / 100,
        color: this.factorColor(value),
        barHeight: 4
      })
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  diagnosisRow(item: DiagnosisItem) {
    Row({ space: AppSpacing.md }) {
      Text(this.riskGlyph(item.severity))
        .width(30)
        .height(30)
        .textAlign(TextAlign.Center)
        .fontSize(AppTypography.caption)
        .fontWeight(FontWeight.Bold)
        .fontColor(StatusPalette.severityColor(item.severity))
        .backgroundColor(StatusPalette.severitySoft(item.severity))
        .borderRadius(AppRadius.sm)

      Column({ space: 3 }) {
        Row({ space: AppSpacing.sm }) {
          Text(item.title)
            .fontSize(AppTypography.body)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.textPrimary)
            .layoutWeight(1)
          Text(Formatter.diagnosisCategoryLabel(item.category))
            .fontSize(9)
            .fontColor(AppColors.textMuted)
        }
        .width('100%')

        Text(item.evidence)
          .fontSize(AppTypography.micro)
          .fontColor(AppColors.textSecondary)
          .lineHeight(17)

        Text(`建议：${item.recommendation}`)
          .fontSize(AppTypography.micro)
          .fontColor(AppColors.textMuted)
          .lineHeight(17)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .padding({ top: 5, bottom: 5 })
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  diagnosticsCard() {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({
        title: '智能故障诊断',
        subtitle: this.snapshot.diagnoses.length > 0
          ? `${this.snapshot.diagnoses.length} 项基于实时数据的诊断`
          : '仅展示有实际数据依据的异常'
      })

      AppCard() {
        if (this.snapshot.diagnoses.length === 0) {
          EmptyState({
            glyph: '✓',
            title: '未发现异常',
            message: '资源、环境、设备与防护指标处于可接受范围。'
          })
        } else {
          Column({ space: AppSpacing.xs }) {
            ForEach(this.snapshot.diagnoses, (item: DiagnosisItem, index: number) => {
              this.diagnosisRow(item)
              if (index < this.snapshot.diagnoses.length - 1) {
                Divider().color(AppColors.border)
              }
            }, (item: DiagnosisItem) => item.id)
          }
          .width('100%')
        }
      }
    }
    .width('100%')
  }

  @Builder
  historyRow(record: DeviceHistoryRecord) {
    Row({ space: AppSpacing.md }) {
      Text(record.deviceName.slice(0, 1))
        .width(30)
        .height(30)
        .textAlign(TextAlign.Center)
        .fontSize(AppTypography.caption)
        .fontWeight(FontWeight.Bold)
        .fontColor(StatusPalette.deviceColor(record.status))
        .backgroundColor(StatusPalette.deviceSoft(record.status))
        .borderRadius(AppRadius.sm)

      Column({ space: 2 }) {
        Text(`${record.deviceName} · ${Formatter.deviceStatusLabel(record.status)}`)
          .fontSize(AppTypography.caption)
          .fontColor(AppColors.textPrimary)
        Text(`${record.reason} · 健康度 ${Formatter.number(record.health, 1)}% · ${Formatter.timeAgo(record.recordedAt)}`)
          .fontSize(AppTypography.micro)
          .fontColor(AppColors.textMuted)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (record.faultCode.length > 0) {
        Text(record.faultCode)
          .fontSize(9)
          .fontColor(AppColors.danger)
          .maxLines(1)
      }
    }
    .width('100%')
    .padding({ top: 4, bottom: 4 })
    .alignItems(VerticalAlign.Center)
  }

  @Builder
  deviceHistoryCard() {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({
        title: '设备运行历史',
        subtitle: '状态、健康度与操作原因变更记录'
      })

      AppCard() {
        if (this.deviceHistory.length === 0) {
          EmptyState({
            glyph: '◇',
            title: '暂无设备历史',
            message: '推进仿真或执行设备操作后会记录状态变化。'
          })
        } else {
          Column({ space: AppSpacing.xs }) {
            ForEach(this.deviceHistory, (record: DeviceHistoryRecord, index: number) => {
              this.historyRow(record)
              if (index < this.deviceHistory.length - 1) {
                Divider().color(AppColors.border)
              }
            }, (record: DeviceHistoryRecord) => `${record.id}`)
          }
          .width('100%')
        }
      }
    }
    .width('100%')
  }

  @Builder
  logRow(log: OperationLog) {
    Column({ space: 2 }) {
      Row({ space: AppSpacing.sm }) {
        Text(Formatter.logCategoryLabel(log.category))
          .fontSize(9)
          .fontColor(AppColors.accent)
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          .backgroundColor(AppColors.accentSoft)
          .borderRadius(AppRadius.sm)
        Text(log.message)
          .fontSize(AppTypography.caption)
          .fontColor(AppColors.textPrimary)
          .layoutWeight(1)
        Text(Formatter.timeAgo(log.createdAt))
          .fontSize(9)
          .fontColor(AppColors.textMuted)
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      if (log.detail.length > 0) {
        Text(log.detail)
          .fontSize(AppTypography.micro)
          .fontColor(AppColors.textMuted)
          .lineHeight(16)
          .width('100%')
      }
    }
    .width('100%')
    .padding({ top: 4, bottom: 4 })
    .alignItems(HorizontalAlign.Start)
  }

  @Builder
  logCard(title: string, subtitle: string, logs: OperationLog[]) {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({ title: title, subtitle: subtitle })
      AppCard() {
        if (logs.length === 0) {
          EmptyState({
            glyph: '◇',
            title: '暂无记录',
            message: '执行仿真或基地操作后会写入本地日志。'
          })
        } else {
          Column({ space: AppSpacing.xs }) {
            ForEach(logs, (log: OperationLog, index: number) => {
              this.logRow(log)
              if (index < logs.length - 1) {
                Divider().color(AppColors.border)
              }
            }, (log: OperationLog) => `${log.id}`)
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
          eyebrow: 'ARK // DIAGNOSTICS',
          title: '诊断与日志',
          subtitle: '真实数据驱动的诊断、设备历史与运行记录',
          actionLabel: this.refreshing ? '读取中' : '刷新',
          onAction: () => this.refresh()
        })

        if (this.loading) {
          LoadingState({ message: '正在分析基地运行数据' })
        } else {
          this.survivalCard()
          this.diagnosticsCard()
          this.deviceHistoryCard()
          this.logCard('仿真日志', '环境、设备、资源、规则与事件周期记录', this.simulationLogs)
          this.logCard('关键操作记录', '人工操作、灾害触发与事件处置记录', this.operationLogs)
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
