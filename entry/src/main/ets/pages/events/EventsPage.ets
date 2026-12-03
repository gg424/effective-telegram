import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';
import { StatusPalette } from '../../common/constants/StatusPalette';
import { AppCard } from '../../components/common/AppCard';
import { EmptyState } from '../../components/common/EmptyState';
import { FeedbackBanner } from '../../components/common/FeedbackBanner';
import { LoadingState } from '../../components/common/LoadingState';
import { PageHeader } from '../../components/common/PageHeader';
import { SectionHeader } from '../../components/common/SectionHeader';
import { SelectorChip } from '../../components/common/SelectorChip';
import { StatTile } from '../../components/common/StatTile';
import { StatusPill } from '../../components/common/StatusPill';
import { DisasterEvent } from '../../models/DisasterEvent';
import { EventSeverity, EventStatus, EventType } from '../../models/Enums';
import { HazardDefinition } from '../../models/HazardDefinition';
import { ActionResult, MockListener, MockSnapshot } from '../../models/MockSnapshot';
import { HazardEngine } from '../../services/HazardEngine';
import { MockService } from '../../services/MockService';
import { Formatter } from '../../utils/Formatter';

const HAZARD_TYPES: EventType[] = [
  EventType.GENERATOR_FAILURE,
  EventType.WATER_SYSTEM_FAILURE,
  EventType.AIR_CIRCULATION_FAILURE,
  EventType.PIPE_LEAK,
  EventType.TEMPERATURE_CONTROL_FAILURE,
  EventType.ENERGY_CRISIS,
  EventType.EXTERNAL_IMPACT
];

@Component
export struct EventsPage {
  @State snapshot: MockSnapshot = MockService.getInstance().getSnapshot();
  @State loading: boolean = true;
  @State filter: string = 'all';
  @State feedback: string = '';
  @State feedbackSuccess: boolean = true;
  @State selectedHazard: EventType = EventType.GENERATOR_FAILURE;
  @State showHazards: boolean = false;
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

  private filteredEvents(): DisasterEvent[] {
    if (this.filter === 'all') {
      return this.snapshot.events;
    }
    const result: DisasterEvent[] = [];
    for (const event of this.snapshot.events) {
      if (this.filter === 'active' && event.status === EventStatus.ACTIVE) {
        result.push(event);
      } else if (this.filter === 'resolved' && event.status === EventStatus.RESOLVED) {
        result.push(event);
      }
    }
    return result;
  }

  private affectedName(event: DisasterEvent): string {
    if (event.affectedDeviceId.length === 0) {
      return '基地全局';
    }
    if (event.affectedDeviceId === 'resource:power') {
      return '电力储备';
    }
    if (event.affectedDeviceId === 'resource:water') {
      return '水源储备';
    }
    if (event.affectedDeviceId === 'resource:food') {
      return '食物储备';
    }
    if (event.affectedDeviceId === 'resource:fuel') {
      return '燃料储备';
    }
    for (const device of this.snapshot.devices) {
      if (device.id === event.affectedDeviceId) {
        return device.name;
      }
    }
    return '未知设备';
  }

  private isSystemEvent(type: EventType): boolean {
    return type === EventType.ENVIRONMENT_ANOMALY ||
      type === EventType.RESOURCE_SHORTAGE ||
      type === EventType.DEVICE_FAULT;
  }

  private severityGlyph(severity: EventSeverity): string {
    if (severity === EventSeverity.CRITICAL) {
      return '危';
    }
    if (severity === EventSeverity.WARNING) {
      return '警';
    }
    return '讯';
  }

  private createDrill(): void {
    this.service.createDrillEvent().then((result: ActionResult) => {
      this.feedback = result.message;
      this.feedbackSuccess = result.success;
    });
  }

  private selectedDefinition(): HazardDefinition {
    return HazardEngine.definition(this.selectedHazard);
  }

  private triggerHazard(): void {
    this.service.triggerHazard(this.selectedHazard).then((result: ActionResult) => {
      this.feedback = result.message;
      this.feedbackSuccess = result.success;
    });
  }

  private resolveEvent(event: DisasterEvent): void {
    this.service.resolveEvent(event.id).then((result: ActionResult) => {
      this.feedback = result.message;
      this.feedbackSuccess = result.success;
    });
  }

  @Builder
  hazardsCard() {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({
        title: '灾害注入与演练',
        subtitle: '触发会真实改变设备、环境或资源状态'
      })

      AppCard() {
        Column({ space: AppSpacing.md }) {
          Row() {
            Text('灾害注入不是提示消息；触发后会生成处理中事件，并立即写入真实业务状态。')
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
              .lineHeight(17)
              .layoutWeight(1)
            Text(this.showHazards ? '收起' : '展开')
              .fontSize(AppTypography.caption)
              .fontColor(AppColors.primary)
              .onClick(() => this.showHazards = !this.showHazards)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          if (this.showHazards) {
            Scroll() {
              Row({ space: AppSpacing.sm }) {
                ForEach(HAZARD_TYPES, (type: EventType) => {
                  SelectorChip({
                    label: HazardEngine.definition(type).title,
                    selected: this.selectedHazard === type,
                    onSelect: () => this.selectedHazard = type
                  })
                }, (type: EventType) => type)
              }
            }
            .width('100%')
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off)

            Column({ space: 6 }) {
              Row() {
                Text(this.selectedDefinition().targetLabel)
                  .fontSize(AppTypography.micro)
                  .fontColor(StatusPalette.severityColor(this.selectedDefinition().severity))
                  .layoutWeight(1)
                Text(Formatter.eventSeverityLabel(this.selectedDefinition().severity))
                  .fontSize(AppTypography.micro)
                  .fontColor(StatusPalette.severityColor(this.selectedDefinition().severity))
              }
              .width('100%')
              Text(this.selectedDefinition().description)
                .fontSize(AppTypography.caption)
                .fontColor(AppColors.textSecondary)
                .lineHeight(18)
                .width('100%')
              Text(`处置方式：${this.selectedDefinition().recoveryLabel}`)
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
                .width('100%')
            }
            .width('100%')
            .padding(AppSpacing.md)
            .backgroundColor(AppColors.surfaceRaised)
            .borderRadius(AppRadius.md)

            Button(`触发：${this.selectedDefinition().title}`)
              .width('100%')
              .height(40)
              .fontSize(AppTypography.caption)
              .fontColor(AppColors.danger)
              .backgroundColor(AppColors.dangerSoft)
              .borderRadius(AppRadius.md)
              .onClick(() => this.triggerHazard())
          }
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  @Builder
  summaryRow() {
    Row({ space: AppSpacing.sm }) {
      Column() {
        StatTile({
          label: '处理中',
          value: `${this.snapshot.statistics.activeEvents}`,
          unit: '起',
          hint: '需要人工关注',
          accentColor: this.snapshot.statistics.activeEvents > 0 ? AppColors.warning : AppColors.success
        })
      }
      .layoutWeight(1)

      Column() {
        StatTile({
          label: '已处理',
          value: `${this.snapshot.statistics.resolvedEvents}`,
          unit: '起',
          hint: '应急处置完成',
          accentColor: AppColors.success
        })
      }
      .layoutWeight(1)

      Column() {
        StatTile({
          label: '事件总数',
          value: `${this.snapshot.events.length}`,
          unit: '起',
          hint: '含应急演练记录',
          accentColor: AppColors.textPrimary
        })
      }
      .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  filterChips() {
    Scroll() {
      Row({ space: AppSpacing.sm }) {
        SelectorChip({
          label: '全部事件',
          selected: this.filter === 'all',
          onSelect: () => this.filter = 'all'
        })
        SelectorChip({
          label: '处理中',
          selected: this.filter === 'active',
          onSelect: () => this.filter = 'active'
        })
        SelectorChip({
          label: '已处理',
          selected: this.filter === 'resolved',
          onSelect: () => this.filter = 'resolved'
        })
      }
    }
    .width('100%')
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
  }

  @Builder
  eventCard(event: DisasterEvent) {
    AppCard() {
      Column({ space: AppSpacing.md }) {
        Row({ space: AppSpacing.md }) {
          Text(this.severityGlyph(event.severity))
            .width(38)
            .height(38)
            .textAlign(TextAlign.Center)
            .fontSize(AppTypography.body)
            .fontWeight(FontWeight.Bold)
            .fontColor(StatusPalette.severityColor(event.severity))
            .backgroundColor(StatusPalette.severitySoft(event.severity))
            .borderRadius(AppRadius.md)

          Column({ space: 2 }) {
            Text(event.title)
              .fontSize(AppTypography.section)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.textPrimary)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(`${Formatter.eventTypeLabel(event.type)} · ${Formatter.timeAgo(event.startedAt)}`)
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          StatusPill({
            label: Formatter.eventStatusLabel(event.status),
            toneColor: StatusPalette.eventStatusColor(event.status),
            toneBackground: StatusPalette.eventStatusSoft(event.status)
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Text(event.description)
          .fontSize(AppTypography.caption)
          .fontColor(AppColors.textSecondary)
          .lineHeight(19)
          .maxLines(3)
          .textOverflow({ overflow: TextOverflow.Ellipsis })

        Row() {
          Text(`影响设备 · ${this.affectedName(event)}`)
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
            .layoutWeight(1)
          Text(Formatter.eventSeverityLabel(event.severity))
            .fontSize(AppTypography.micro)
            .fontColor(StatusPalette.severityColor(event.severity))
        }
        .width('100%')

        if (event.status === EventStatus.ACTIVE) {
          Divider()
            .color(AppColors.border)
          Row() {
            if (HazardEngine.isHazard(event.type)) {
              Text('灾害影响已发生，可执行应急处置恢复状态')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.warning)
                .layoutWeight(1)
              Text('应急处置')
                .fontSize(AppTypography.caption)
                .fontColor(AppColors.success)
                .padding({
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  top: AppSpacing.sm,
                  bottom: AppSpacing.sm
                })
                .backgroundColor(AppColors.successSoft)
                .borderRadius(AppRadius.pill)
                .onClick(() => this.resolveEvent(event))
            } else if (this.isSystemEvent(event.type)) {
              Text('系统自动跟踪，条件恢复后自动关闭')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.warning)
                .layoutWeight(1)
              StatusPill({
                label: '自动跟踪',
                toneColor: AppColors.accent,
                toneBackground: AppColors.accentSoft
              })
            } else {
              Text('事件正在处理中')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.warning)
                .layoutWeight(1)
              Text(event.type === EventType.DRILL ? '结束演练' : '标记为已处理')
                .fontSize(AppTypography.caption)
                .fontColor(AppColors.success)
                .padding({
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  top: AppSpacing.sm,
                  bottom: AppSpacing.sm
                })
                .backgroundColor(AppColors.successSoft)
                .borderRadius(AppRadius.pill)
                .onClick(() => this.resolveEvent(event))
            }
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        } else {
          Column({ space: 4 }) {
            Row() {
              Text(`处理完成 ${Formatter.timeAgo(event.resolvedAt)}`)
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.success)
            }
            .width('100%')
            if (event.resolution.length > 0) {
              Text(`处置记录：${event.resolution}`)
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
                .lineHeight(17)
                .width('100%')
            }
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
        }
      }
      .width('100%')
    }
  }

  build() {
    Scroll() {
      Column({ space: AppSpacing.lg }) {
        PageHeader({
          eyebrow: 'ARK // EVENTS',
          title: '事件中心',
          subtitle: '接收基地异常、外部冲击与应急演练事件',
          actionLabel: '发起演练',
          onAction: () => this.createDrill()
        })

        if (this.loading) {
          LoadingState({ message: '正在接入事件告警通道' })
        } else {
          FeedbackBanner({
            message: this.feedback,
            success: this.feedbackSuccess,
            onDismiss: () => this.feedback = ''
          })
          this.summaryRow()
          this.hazardsCard()
          this.filterChips()

          if (this.filteredEvents().length === 0) {
            AppCard() {
              EmptyState({
                glyph: '◇',
                title: '没有符合条件的事件',
                message: this.filter === 'active' ? '当前没有处理中的事件，基地运行平稳。' : '切换筛选条件查看其他事件记录。',
                actionLabel: '查看全部事件',
                onAction: () => this.filter = 'all'
              })
            }
          } else {
            Column({ space: AppSpacing.sm }) {
              ForEach(this.filteredEvents(), (event: DisasterEvent) => {
                this.eventCard(event)
              }, (event: DisasterEvent) => event.id)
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
