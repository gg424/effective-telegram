import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';
import { AppCard } from '../../components/common/AppCard';
import { EmptyState } from '../../components/common/EmptyState';
import { FeedbackBanner } from '../../components/common/FeedbackBanner';
import { LoadingState } from '../../components/common/LoadingState';
import { PageHeader } from '../../components/common/PageHeader';
import { SelectorChip } from '../../components/common/SelectorChip';
import { StatTile } from '../../components/common/StatTile';
import { StatusPill } from '../../components/common/StatusPill';
import { AutomationRule } from '../../models/AutomationRule';
import { Device } from '../../models/Device';
import {
  ComparisonOperator,
  MetricKey,
  RuleAction
} from '../../models/Enums';
import {
  ActionResult,
  AddRuleInput,
  MockListener,
  MockSnapshot
} from '../../models/MockSnapshot';
import { MockService } from '../../services/MockService';
import { Formatter } from '../../utils/Formatter';

const RULE_METRICS: MetricKey[] = [
  MetricKey.TEMPERATURE,
  MetricKey.HUMIDITY,
  MetricKey.OXYGEN,
  MetricKey.CO2,
  MetricKey.SOIL_MOISTURE,
  MetricKey.POWER,
  MetricKey.WATER,
  MetricKey.FOOD,
  MetricKey.FUEL
];

const RULE_OPERATORS: ComparisonOperator[] = [
  ComparisonOperator.GT,
  ComparisonOperator.GTE,
  ComparisonOperator.LT,
  ComparisonOperator.LTE
];

@Component
export struct AutomationPage {
  @State snapshot: MockSnapshot = MockService.getInstance().getSnapshot();
  @State loading: boolean = true;
  @State showForm: boolean = false;
  @State editingRuleId: string = '';
  @State formName: string = '';
  @State formMetric: MetricKey = MetricKey.OXYGEN;
  @State formOperator: ComparisonOperator = ComparisonOperator.LT;
  @State formThreshold: string = '';
  @State formCooldown: string = '60';
  @State formTarget: string = 'air-01';
  @State formAction: RuleAction = RuleAction.TURN_ON;
  @State feedback: string = '';
  @State feedbackSuccess: boolean = true;
  @State pendingDeleteId: string = '';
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

  private deviceName(deviceId: string): string {
    for (const device of this.snapshot.devices) {
      if (device.id === deviceId) {
        return device.name;
      }
    }
    return '未知设备';
  }

  private triggerTotal(): number {
    let total: number = 0;
    for (const rule of this.snapshot.rules) {
      total += rule.triggerCount;
    }
    return total;
  }

  private metricUnit(metric: MetricKey): string {
    switch (metric) {
      case MetricKey.TEMPERATURE:
        return '°C';
      case MetricKey.HUMIDITY:
      case MetricKey.OXYGEN:
      case MetricKey.SOIL_MOISTURE:
        return '%';
      case MetricKey.CO2:
        return 'ppm';
      case MetricKey.POWER:
        return 'kWh';
      case MetricKey.WATER:
      case MetricKey.FUEL:
        return 'L';
      case MetricKey.FOOD:
        return 'kg';
      default:
        return '';
    }
  }

  private onToggle(rule: AutomationRule, enabled: boolean): void {
    this.service.setRuleEnabled(rule.id, enabled).then((result: ActionResult) => {
      this.feedback = result.message;
      this.feedbackSuccess = result.success;
    });
  }

  private requestDelete(rule: AutomationRule): void {
    if (this.pendingDeleteId === rule.id) {
      this.service.deleteRule(rule.id).then((result: ActionResult) => {
        this.feedback = result.message;
        this.feedbackSuccess = result.success;
        this.pendingDeleteId = '';
      });
    } else {
      this.pendingDeleteId = rule.id;
    }
  }

  private submitRule(): void {
    const input: AddRuleInput = {
      name: this.formName,
      metric: this.formMetric,
      compareOperator: this.formOperator,
      threshold: Number(this.formThreshold),
      targetDeviceId: this.formTarget,
      ruleAction: this.formAction,
      cooldownSeconds: Number(this.formCooldown)
    };
    const request: Promise<ActionResult> = this.editingRuleId.length > 0
      ? this.service.updateRule(this.editingRuleId, input)
      : this.service.addRule(input);
    request.then((result: ActionResult) => {
      this.feedback = result.message;
      this.feedbackSuccess = result.success;
      if (result.success) {
        this.resetForm();
      }
    });
  }

  private startEdit(rule: AutomationRule): void {
    this.editingRuleId = rule.id;
    this.formName = rule.name;
    this.formMetric = rule.metric;
    this.formOperator = rule.compareOperator;
    this.formThreshold = Formatter.number(rule.threshold, 1);
    this.formCooldown = `${rule.cooldownSeconds}`;
    this.formTarget = rule.targetDeviceId;
    this.formAction = rule.ruleAction;
    this.pendingDeleteId = '';
    this.showForm = true;
  }

  private resetForm(): void {
    this.showForm = false;
    this.editingRuleId = '';
    this.formName = '';
    this.formThreshold = '';
    this.formCooldown = '60';
    this.formMetric = MetricKey.OXYGEN;
    this.formOperator = ComparisonOperator.LT;
    this.formAction = RuleAction.TURN_ON;
  }

  private cancelForm(): void {
    this.resetForm();
    this.pendingDeleteId = '';
  }

  private toggleForm(): void {
    if (this.showForm) {
      this.cancelForm();
    } else {
      this.resetForm();
      this.showForm = true;
    }
  }

  @Builder
  summaryRow() {
    Row({ space: AppSpacing.sm }) {
      Column() {
        StatTile({
          label: '规则总数',
          value: `${this.snapshot.statistics.totalRules}`,
          unit: '条',
          hint: '自动化控制策略',
          accentColor: AppColors.textPrimary
        })
      }
      .layoutWeight(1)

      Column() {
        StatTile({
          label: '已启用',
          value: `${this.snapshot.statistics.activeRules}`,
          unit: '条',
          hint: '正在监听指标',
          accentColor: AppColors.primary
        })
      }
      .layoutWeight(1)

      Column() {
        StatTile({
          label: '累计触发',
          value: `${this.triggerTotal()}`,
          unit: '次',
          hint: '自动化执行记录',
          accentColor: AppColors.accent
        })
      }
      .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  ruleCard(rule: AutomationRule) {
    AppCard() {
      Column({ space: AppSpacing.md }) {
        Row({ space: AppSpacing.md }) {
          Text(rule.name.slice(0, 1))
            .width(38)
            .height(38)
            .textAlign(TextAlign.Center)
            .fontSize(AppTypography.section)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.primary)
            .backgroundColor(AppColors.primarySoft)
            .borderRadius(AppRadius.md)

          Column({ space: 2 }) {
            Text(rule.name)
              .fontSize(AppTypography.section)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.textPrimary)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(`优先级 ${rule.priority} · 冷却 ${rule.cooldownSeconds}s`)
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          StatusPill({
            label: rule.enabled ? '已启用' : '已停用',
            toneColor: rule.enabled ? AppColors.primary : AppColors.textMuted,
            toneBackground: rule.enabled ? AppColors.primarySoft : AppColors.surfaceRaised
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Column({ space: AppSpacing.sm }) {
          Row({ space: AppSpacing.sm }) {
            Text('当')
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
            Text(Formatter.metricLabel(rule.metric))
              .fontSize(AppTypography.caption)
              .fontColor(AppColors.textSecondary)
            Text(Formatter.comparisonLabel(rule.compareOperator))
              .fontSize(AppTypography.caption)
              .fontColor(AppColors.textMuted)
            Text(Formatter.metricValue(rule.metric, rule.threshold))
              .fontSize(AppTypography.caption)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.warning)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Row({ space: AppSpacing.sm }) {
            Text('则')
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
            Text(Formatter.ruleActionLabel(rule.ruleAction))
              .fontSize(AppTypography.caption)
              .fontColor(AppColors.textSecondary)
            Text(this.deviceName(rule.targetDeviceId))
              .fontSize(AppTypography.caption)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.primary)
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)
        }
        .width('100%')
        .padding(AppSpacing.sm)
        .backgroundColor(AppColors.background)
        .borderRadius(AppRadius.md)

        Divider()
          .color(AppColors.border)

        Row({ space: AppSpacing.md }) {
          Text(`触发 ${rule.triggerCount} 次`)
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)

          if (rule.lastTriggeredAt > 0) {
            Text(`上次 ${Formatter.timeAgo(rule.lastTriggeredAt)}`)
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
          }

          Blank()

          if (this.pendingDeleteId === rule.id) {
            Text('取消')
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
              .onClick(() => this.pendingDeleteId = '')
            Text('确认删除')
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.danger)
              .padding({
                left: AppSpacing.sm,
                right: AppSpacing.sm,
                top: AppSpacing.xs,
                bottom: AppSpacing.xs
              })
              .backgroundColor(AppColors.dangerSoft)
              .borderRadius(AppRadius.sm)
              .onClick(() => this.requestDelete(rule))
          } else {
            Text('编辑')
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.accent)
              .onClick(() => this.startEdit(rule))
            Text('删除')
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
              .onClick(() => this.requestDelete(rule))
          }

          Toggle({ type: ToggleType.Switch, isOn: rule.enabled })
            .selectedColor(AppColors.primary)
            .onChange((isOn: boolean) => this.onToggle(rule, isOn))
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
      .width('100%')
    }
  }

  @Builder
  addRuleForm() {
    AppCard({ elevated: true }) {
      Column({ space: AppSpacing.md }) {
        Row() {
          Text(this.editingRuleId.length > 0 ? '编辑自动化规则' : '创建自动化规则')
            .fontSize(AppTypography.section)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.textPrimary)
            .layoutWeight(1)
          Text('取消')
            .fontSize(AppTypography.caption)
            .fontColor(AppColors.textMuted)
            .onClick(() => this.cancelForm())
        }
        .width('100%')

        Column({ space: 6 }) {
          Text('规则名称')
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
          TextInput({ text: this.formName, placeholder: '例如：氧气过低时启动通风' })
            .height(42)
            .fontSize(AppTypography.body)
            .fontColor(AppColors.textPrimary)
            .placeholderColor(AppColors.textMuted)
            .backgroundColor(AppColors.background)
            .borderRadius(AppRadius.md)
            .border({ width: 1, color: AppColors.border })
            .padding({ left: AppSpacing.md, right: AppSpacing.md })
            .onChange((value: string) => this.formName = value)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')

        Column({ space: 6 }) {
          Text('监测指标')
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
          Scroll() {
            Row({ space: AppSpacing.sm }) {
              ForEach(RULE_METRICS, (metric: MetricKey) => {
                SelectorChip({
                  label: Formatter.metricLabel(metric),
                  selected: this.formMetric === metric,
                  onSelect: () => this.formMetric = metric
                })
              }, (metric: MetricKey) => metric)
            }
          }
          .width('100%')
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')

        Row({ space: AppSpacing.sm }) {
          Column({ space: 6 }) {
            Text('比较条件')
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
            Scroll() {
              Row({ space: AppSpacing.sm }) {
                ForEach(RULE_OPERATORS, (operator: ComparisonOperator) => {
                  SelectorChip({
                    label: Formatter.comparisonLabel(operator),
                    selected: this.formOperator === operator,
                    onSelect: () => this.formOperator = operator
                  })
                }, (operator: ComparisonOperator) => operator)
              }
            }
            .width('100%')
            .scrollable(ScrollDirection.Horizontal)
            .scrollBar(BarState.Off)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
        }
        .width('100%')

        Column({ space: 6 }) {
          Text(`触发阈值 (${this.metricUnit(this.formMetric)})`)
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
          TextInput({ text: this.formThreshold, placeholder: '输入阈值' })
            .type(InputType.Number)
            .height(42)
            .fontSize(AppTypography.body)
            .fontColor(AppColors.textPrimary)
            .placeholderColor(AppColors.textMuted)
            .backgroundColor(AppColors.background)
            .borderRadius(AppRadius.md)
            .border({ width: 1, color: AppColors.border })
            .padding({ left: AppSpacing.md, right: AppSpacing.md })
            .onChange((value: string) => this.formThreshold = value)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')

        Column({ space: 6 }) {
          Text('冷却时间 (秒)')
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
          TextInput({ text: this.formCooldown, placeholder: '10 - 3600' })
            .type(InputType.Number)
            .height(42)
            .fontSize(AppTypography.body)
            .fontColor(AppColors.textPrimary)
            .placeholderColor(AppColors.textMuted)
            .backgroundColor(AppColors.background)
            .borderRadius(AppRadius.md)
            .border({ width: 1, color: AppColors.border })
            .padding({ left: AppSpacing.md, right: AppSpacing.md })
            .onChange((value: string) => this.formCooldown = value)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')

        Column({ space: 6 }) {
          Text('目标设备')
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
          Scroll() {
            Row({ space: AppSpacing.sm }) {
              ForEach(this.snapshot.devices, (device: Device) => {
                SelectorChip({
                  label: device.name,
                  selected: this.formTarget === device.id,
                  onSelect: () => this.formTarget = device.id
                })
              }, (device: Device) => device.id)
            }
          }
          .width('100%')
          .scrollable(ScrollDirection.Horizontal)
          .scrollBar(BarState.Off)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')

        Column({ space: 6 }) {
          Text('执行动作')
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
          Row({ space: AppSpacing.sm }) {
            SelectorChip({
              label: '启动设备',
              selected: this.formAction === RuleAction.TURN_ON,
              onSelect: () => this.formAction = RuleAction.TURN_ON
            })
            SelectorChip({
              label: '关闭设备',
              selected: this.formAction === RuleAction.TURN_OFF,
              onSelect: () => this.formAction = RuleAction.TURN_OFF
            })
          }
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')

        Button(this.editingRuleId.length > 0 ? '保存修改' : '创建规则')
          .width('100%')
          .height(42)
          .fontSize(AppTypography.body)
          .fontColor(AppColors.onPrimary)
          .fontWeight(FontWeight.Medium)
          .backgroundColor(AppColors.primary)
          .borderRadius(AppRadius.md)
          .onClick(() => this.submitRule())
      }
      .width('100%')
    }
  }

  build() {
    Scroll() {
      Column({ space: AppSpacing.lg }) {
        PageHeader({
          eyebrow: 'ARK // AUTOMATION',
          title: '自动化规则',
          subtitle: '用指标阈值驱动设备启停，减少人工干预',
          actionLabel: this.showForm ? '收起' : '新增规则',
          onAction: () => this.toggleForm()
        })

        if (this.loading) {
          LoadingState({ message: '正在加载规则引擎' })
        } else {
          FeedbackBanner({
            message: this.feedback,
            success: this.feedbackSuccess,
            onDismiss: () => this.feedback = ''
          })
          this.summaryRow()
          if (this.showForm) {
            this.addRuleForm()
          }

          if (this.snapshot.rules.length === 0) {
            AppCard() {
              EmptyState({
                glyph: '规',
                title: '还没有自动化规则',
                message: '创建规则，让基地在指标异常时自动响应。',
                actionLabel: '创建第一条规则',
                onAction: () => this.showForm = true
              })
            }
          } else {
            Column({ space: AppSpacing.sm }) {
              ForEach(this.snapshot.rules, (rule: AutomationRule) => {
                this.ruleCard(rule)
              }, (rule: AutomationRule) => rule.id)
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
