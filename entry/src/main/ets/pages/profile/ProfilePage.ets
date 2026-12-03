import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';
import { StatusPalette } from '../../common/constants/StatusPalette';
import { AppCard } from '../../components/common/AppCard';
import { FeedbackBanner } from '../../components/common/FeedbackBanner';
import { LoadingState } from '../../components/common/LoadingState';
import { PageHeader } from '../../components/common/PageHeader';
import { SectionHeader } from '../../components/common/SectionHeader';
import { SelectorChip } from '../../components/common/SelectorChip';
import { SettingsRow } from '../../components/common/SettingsRow';
import { StatusPill } from '../../components/common/StatusPill';
import { BaseConfig } from '../../models/BaseConfig';
import { RunMode } from '../../models/Enums';
import { ModuleKey } from '../../models/NavItem';
import { ActionResult, MockListener, MockSnapshot } from '../../models/MockSnapshot';
import { MockService } from '../../services/MockService';
import { SimulationService } from '../../services/SimulationService';
import { Formatter } from '../../utils/Formatter';

const RUN_MODES: RunMode[] = [RunMode.ECO, RunMode.NORMAL, RunMode.EMERGENCY];
const SPEED_OPTIONS: number[] = [0.5, 1, 2, 4];

@Component
export struct ProfilePage {
  onNavigate: (key: ModuleKey) => void = () => {
  };
  @State snapshot: MockSnapshot = MockService.getInstance().getSnapshot();
  @State loading: boolean = true;
  @State formName: string = '';
  @State formRunMode: RunMode = RunMode.NORMAL;
  @State formSpeed: number = 1;
  @State feedback: string = '';
  @State feedbackSuccess: boolean = true;
  @State confirmReset: boolean = false;
  private service: MockService = MockService.getInstance();
  private listener: MockListener = (snapshot: MockSnapshot) => {
    this.snapshot = snapshot;
  };

  aboutToAppear(): void {
    this.service.subscribe(this.listener);
    this.service.initialize().then(() => {
      this.snapshot = this.service.getSnapshot();
      this.loadForm();
      this.loading = false;
    });
  }

  aboutToDisappear(): void {
    this.service.unsubscribe(this.listener);
  }

  private loadForm(): void {
    this.formName = this.snapshot.baseConfig.baseName;
    this.formRunMode = this.snapshot.baseConfig.runMode;
    this.formSpeed = this.snapshot.baseConfig.simulationSpeed;
  }

  private showResult(result: ActionResult): void {
    this.feedback = result.message;
    this.feedbackSuccess = result.success;
  }

  private saveSettings(): void {
    const config: BaseConfig = {
      baseName: this.formName,
      runMode: this.formRunMode,
      simulationSpeed: this.formSpeed,
      automationEnabled: this.snapshot.baseConfig.automationEnabled,
      notificationsEnabled: this.snapshot.baseConfig.notificationsEnabled
    };
    this.service.saveBaseConfig(config).then((result: ActionResult) => {
      this.showResult(result);
      if (result.success) {
        this.loadForm();
      }
    });
  }

  private onAutomationChange(enabled: boolean): void {
    this.service.setAutomationEnabled(enabled).then((result: ActionResult) => {
      this.showResult(result);
    });
  }

  private onNotificationsChange(enabled: boolean): void {
    this.service.setNotificationsEnabled(enabled).then((result: ActionResult) => {
      this.showResult(result);
    });
  }

  private requestReset(): void {
    if (!this.confirmReset) {
      this.confirmReset = true;
      return;
    }
    this.service.reset().then((result: ActionResult) => {
      this.showResult(result);
      this.confirmReset = false;
      if (result.success) {
        this.loadForm();
      }
    });
  }

  private speedLabel(value: number): string {
    return `x${Formatter.number(value, 1)}`;
  }

  private toggleSimulation(): void {
    const simulation: SimulationService = SimulationService.getInstance();
    if (this.snapshot.simulation.running) {
      simulation.stop();
      this.feedback = '仿真调度已暂停';
    } else {
      simulation.start();
      this.feedback = '仿真调度已恢复';
    }
    this.feedbackSuccess = true;
  }

  private advanceSimulation(): void {
    SimulationService.getInstance().tickNow().then((result: ActionResult) => {
      this.showResult(result);
    });
  }

  @Builder
  identityCard() {
    Column({ space: AppSpacing.md }) {
      Row({ space: AppSpacing.md }) {
        Text(this.snapshot.baseConfig.baseName.slice(0, 1))
          .width(52)
          .height(52)
          .textAlign(TextAlign.Center)
          .fontSize(AppTypography.title)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.onPrimary)
          .backgroundColor(AppColors.primary)
          .borderRadius(AppRadius.lg)

        Column({ space: 3 }) {
          Text(this.snapshot.baseConfig.baseName)
            .fontSize(AppTypography.title)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.textPrimary)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Text(`${Formatter.runModeLabel(this.snapshot.baseConfig.runMode)} · 仿真 ${this.speedLabel(this.snapshot.baseConfig.simulationSpeed)}`)
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        StatusPill({
          label: this.snapshot.summary.levelLabel,
          toneColor: StatusPalette.survivalColor(this.snapshot.summary.level),
          toneBackground: StatusPalette.survivalSoft(this.snapshot.summary.level)
        })
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Divider()
        .color(AppColors.border)

      Row() {
        Column({ space: 3 }) {
          Text(`${this.snapshot.summary.runningDevices}/${this.snapshot.summary.totalDevices}`)
            .fontSize(AppTypography.section)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.primary)
          Text('在线设备')
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Column({ space: 3 }) {
          Text(`${this.snapshot.statistics.activeRules}`)
            .fontSize(AppTypography.section)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.accent)
          Text('启用规则')
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Column({ space: 3 }) {
          Text(`${this.snapshot.summary.activeEvents}`)
            .fontSize(AppTypography.section)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.snapshot.summary.activeEvents > 0 ? AppColors.warning : AppColors.success)
          Text('处理中事件')
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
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
  modulesCard() {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({
        title: '控制模块',
        subtitle: '二级功能入口'
      })

      AppCard({ contentPadding: AppSpacing.md }) {
        Column() {
          SettingsRow({
            glyph: '自',
            title: '自动化规则',
            subtitle: '阈值联动与设备启停',
            value: `${this.snapshot.statistics.activeRules}/${this.snapshot.statistics.totalRules}`,
            onPress: () => this.onNavigate(ModuleKey.AUTOMATION)
          })
          Divider()
            .color(AppColors.border)
          SettingsRow({
            glyph: '警',
            title: '事件中心',
            subtitle: '异常告警与应急演练',
            value: `${this.snapshot.statistics.activeEvents} 起`,
            onPress: () => this.onNavigate(ModuleKey.EVENTS)
          })
          Divider()
            .color(AppColors.border)
          SettingsRow({
            glyph: '统',
            title: '数据统计',
            subtitle: '健康、资源与七日趋势',
            value: `${Formatter.number(this.snapshot.summary.survivalIndex, 0)}`,
            onPress: () => this.onNavigate(ModuleKey.STATISTICS)
          })
          Divider()
            .color(AppColors.border)
          SettingsRow({
            glyph: '诊',
            title: '诊断与日志',
            subtitle: '故障诊断、设备历史与仿真记录',
            value: `${this.snapshot.diagnoses.length} 项`,
            onPress: () => this.onNavigate(ModuleKey.DIAGNOSTICS)
          })
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  @Builder
  settingsCard() {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({
        title: '基地设置',
        subtitle: '名称、运行模式与仿真参数'
      })

      AppCard() {
        Column({ space: AppSpacing.md }) {
          Column({ space: 6 }) {
            Text('基地名称')
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
            TextInput({ text: this.formName, placeholder: '输入基地名称' })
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
            Text('运行模式')
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
            Row({ space: AppSpacing.sm }) {
              ForEach(RUN_MODES, (mode: RunMode) => {
                SelectorChip({
                  label: Formatter.runModeLabel(mode),
                  selected: this.formRunMode === mode,
                  onSelect: () => this.formRunMode = mode
                })
              }, (mode: RunMode) => mode)
            }
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')

          Column({ space: 6 }) {
            Text('仿真速度')
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
            Row({ space: AppSpacing.sm }) {
              ForEach(SPEED_OPTIONS, (speed: number) => {
                SelectorChip({
                  label: this.speedLabel(speed),
                  selected: this.formSpeed === speed,
                  onSelect: () => this.formSpeed = speed
                })
              }, (speed: number) => `${speed}`)
            }
          }
          .alignItems(HorizontalAlign.Start)
          .width('100%')

          Divider()
            .color(AppColors.border)

          Row({ space: AppSpacing.md }) {
            Column({ space: 2 }) {
              Text('自动化联动')
                .fontSize(AppTypography.body)
                .fontColor(AppColors.textPrimary)
              Text('允许规则自动控制设备')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Toggle({ type: ToggleType.Switch, isOn: this.snapshot.baseConfig.automationEnabled })
              .selectedColor(AppColors.primary)
              .onChange((isOn: boolean) => this.onAutomationChange(isOn))
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Row({ space: AppSpacing.md }) {
            Column({ space: 2 }) {
              Text('异常通知')
                .fontSize(AppTypography.body)
                .fontColor(AppColors.textPrimary)
              Text('在事件中心提示关键告警')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Toggle({ type: ToggleType.Switch, isOn: this.snapshot.baseConfig.notificationsEnabled })
              .selectedColor(AppColors.primary)
              .onChange((isOn: boolean) => this.onNotificationsChange(isOn))
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Button('保存基地设置')
            .width('100%')
            .height(42)
            .fontSize(AppTypography.body)
            .fontColor(AppColors.onPrimary)
            .fontWeight(FontWeight.Medium)
            .backgroundColor(AppColors.primary)
            .borderRadius(AppRadius.md)
            .onClick(() => this.saveSettings())
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  @Builder
  simulationCard() {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({
        title: '仿真调度',
        subtitle: '唯一 SimulationService 周期'
      })

      AppCard() {
        Column({ space: AppSpacing.md }) {
          Row() {
            Column({ space: 2 }) {
              Text('基地仿真循环')
                .fontSize(AppTypography.body)
                .fontColor(AppColors.textPrimary)
              Text('环境 → 设备 → 资源 → 规则 → 事件')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            StatusPill({
              label: this.snapshot.simulation.running ? '运行中' : '已暂停',
              toneColor: this.snapshot.simulation.running ? AppColors.success : AppColors.warning,
              toneBackground: this.snapshot.simulation.running ? AppColors.successSoft : AppColors.warningSoft
            })
          }
          .width('100%')
          .alignItems(VerticalAlign.Center)

          Row() {
            Column({ space: 2 }) {
              Text(`${this.snapshot.simulation.tickCount}`)
                .fontSize(AppTypography.section)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppColors.primary)
              Text('仿真周期')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Column({ space: 2 }) {
              Text(Formatter.hours(this.snapshot.simulation.simulatedHours))
                .fontSize(AppTypography.section)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppColors.accent)
              Text('累计仿真时间')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)

            Column({ space: 2 }) {
              Text(Formatter.timeAgo(this.snapshot.simulation.lastTickAt))
                .fontSize(AppTypography.section)
                .fontWeight(FontWeight.Bold)
                .fontColor(AppColors.textSecondary)
              Text('最近周期')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
          .width('100%')

          if (this.snapshot.simulation.lastError.length > 0) {
            Text(`最近异常：${this.snapshot.simulation.lastError}`)
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.danger)
              .width('100%')
          }

          Row({ space: AppSpacing.sm }) {
            Button(this.snapshot.simulation.running ? '暂停仿真' : '继续仿真')
              .layoutWeight(1)
              .height(38)
              .fontSize(AppTypography.caption)
              .fontColor(AppColors.primary)
              .backgroundColor(AppColors.primarySoft)
              .borderRadius(AppRadius.md)
              .onClick(() => this.toggleSimulation())

            Button('立即推进')
              .layoutWeight(1)
              .height(38)
              .fontSize(AppTypography.caption)
              .fontColor(AppColors.accent)
              .backgroundColor(AppColors.accentSoft)
              .borderRadius(AppRadius.md)
              .onClick(() => this.advanceSimulation())
          }
          .width('100%')
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  @Builder
  dangerCard() {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({
        title: '数据管理',
        subtitle: '本地数据操作'
      })

      AppCard() {
        Column({ space: AppSpacing.md }) {
          if (this.confirmReset) {
            Text('确认恢复初始数据？当前设备、规则与事件改动将丢失。')
              .fontSize(AppTypography.caption)
              .fontColor(AppColors.danger)
              .lineHeight(19)
            Row({ space: AppSpacing.sm }) {
              Button('取消')
                .layoutWeight(1)
                .height(38)
                .fontSize(AppTypography.caption)
                .fontColor(AppColors.textSecondary)
                .backgroundColor(AppColors.surfaceRaised)
                .borderRadius(AppRadius.md)
                .onClick(() => this.confirmReset = false)
              Button('确认重置')
                .layoutWeight(1)
                .height(38)
                .fontSize(AppTypography.caption)
                .fontColor(AppColors.danger)
                .backgroundColor(AppColors.dangerSoft)
                .borderRadius(AppRadius.md)
                .onClick(() => this.requestReset())
            }
            .width('100%')
          } else {
            Row({ space: AppSpacing.md }) {
              Column({ space: 2 }) {
                Text('恢复初始数据')
                  .fontSize(AppTypography.body)
                  .fontColor(AppColors.textPrimary)
                Text('重新载入预置设备、规则、事件与资源')
                  .fontSize(AppTypography.micro)
                  .fontColor(AppColors.textMuted)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Text('重置')
                .fontSize(AppTypography.caption)
                .fontColor(AppColors.danger)
                .padding({
                  left: AppSpacing.md,
                  right: AppSpacing.md,
                  top: AppSpacing.sm,
                  bottom: AppSpacing.sm
                })
                .backgroundColor(AppColors.dangerSoft)
                .borderRadius(AppRadius.pill)
                .onClick(() => this.requestReset())
            }
            .width('100%')
            .alignItems(VerticalAlign.Center)
          }
        }
        .width('100%')
      }
    }
    .width('100%')
  }

  @Builder
  aboutCard() {
    Column({ space: AppSpacing.xs }) {
      SectionHeader({
        title: '关于方舟',
        subtitle: '应用与数据说明'
      })

      AppCard() {
        Column({ space: AppSpacing.sm }) {
          Row() {
            Text('末日方舟 ARK SURVIVAL')
              .fontSize(AppTypography.body)
              .fontColor(AppColors.textPrimary)
              .layoutWeight(1)
            Text('v0.6.0')
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.primary)
          }
          .width('100%')

          Text('末日生存基地管理与自动化仿真系统。业务数据与设备历史保存在本地关系数据库，基地设置保存在 Preferences；统一仿真服务驱动环境、设备、资源、规则与灾害联动。')
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
            .lineHeight(17)

          Row() {
            Text('HarmonyOS · ArkTS · ArkUI')
              .fontSize(9)
              .fontColor(AppColors.textMuted)
            Blank()
            Text('阶段六')
              .fontSize(9)
              .fontColor(AppColors.primary)
          }
          .width('100%')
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
          eyebrow: 'ARK // PROFILE',
          title: '我的基地',
          subtitle: '管理基地身份、模块入口与运行参数'
        })

        if (this.loading) {
          LoadingState({ message: '正在读取基地档案' })
        } else {
          FeedbackBanner({
            message: this.feedback,
            success: this.feedbackSuccess,
            onDismiss: () => this.feedback = ''
          })
          this.identityCard()
          this.modulesCard()
          this.settingsCard()
          this.simulationCard()
          this.dangerCard()
          this.aboutCard()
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
