import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';
import { SimulationConstants } from '../../common/constants/SimulationConstants';
import { StatusPalette } from '../../common/constants/StatusPalette';
import { AppCard } from '../../components/common/AppCard';
import { EmptyState } from '../../components/common/EmptyState';
import { FeedbackBanner } from '../../components/common/FeedbackBanner';
import { LoadingState } from '../../components/common/LoadingState';
import { PageHeader } from '../../components/common/PageHeader';
import { ProgressBar } from '../../components/common/ProgressBar';
import { SelectorChip } from '../../components/common/SelectorChip';
import { StatTile } from '../../components/common/StatTile';
import { StatusPill } from '../../components/common/StatusPill';
import { Device } from '../../models/Device';
import { DeviceStatus, DeviceType } from '../../models/Enums';
import { ActionResult, AddDeviceInput, MockListener, MockSnapshot } from '../../models/MockSnapshot';
import { MockService } from '../../services/MockService';
import { Formatter } from '../../utils/Formatter';

const DEVICE_TYPES: DeviceType[] = [
  DeviceType.GENERATOR,
  DeviceType.WATER_PURIFIER,
  DeviceType.AIR_CIRCULATOR,
  DeviceType.REFRIGERATOR,
  DeviceType.HEATER,
  DeviceType.LIGHTING,
  DeviceType.HYDROPONICS,
  DeviceType.DEFENSE
];

@Component
export struct DevicesPage {
  @State snapshot: MockSnapshot = MockService.getInstance().getSnapshot();
  @State loading: boolean = true;
  @State filter: string = 'all';
  @State showAddForm: boolean = false;
  @State formName: string = '';
  @State formType: DeviceType = DeviceType.GENERATOR;
  @State formDraw: string = '';
  @State formOutput: string = '';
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

  private filteredDevices(): Device[] {
    if (this.filter === 'all') {
      return this.snapshot.devices;
    }
    const result: Device[] = [];
    for (const device of this.snapshot.devices) {
      if (this.filter === 'running' && device.status === DeviceStatus.RUNNING) {
        result.push(device);
      } else if (this.filter === 'idle' && device.status === DeviceStatus.IDLE) {
        result.push(device);
      } else if (this.filter === 'fault' && device.status === DeviceStatus.FAULT) {
        result.push(device);
      }
    }
    return result;
  }

  private filterLabel(): string {
    switch (this.filter) {
      case 'running':
        return '运行中设备';
      case 'idle':
        return '待机设备';
      case 'fault':
        return '故障设备';
      default:
        return '全部设备';
    }
  }

  private showResult(result: ActionResult): void {
    this.feedback = result.message;
    this.feedbackSuccess = result.success;
  }

  private onToggle(device: Device, enabled: boolean): void {
    this.service.toggleDevice(device.id).then((result: ActionResult) => {
      this.showResult(result);
    });
  }

  private onRepair(device: Device): void {
    this.service.repairDevice(device.id).then((result: ActionResult) => {
      this.showResult(result);
    });
  }

  private submitDevice(): void {
    const input: AddDeviceInput = {
      name: this.formName,
      type: this.formType,
      powerDrawWatts: Number(this.formDraw),
      powerOutputWatts: Number(this.formOutput)
    };
    this.service.addDevice(input).then((result: ActionResult) => {
      this.showResult(result);
      if (result.success) {
        this.formName = '';
        this.formDraw = '';
        this.formOutput = '';
        this.formType = DeviceType.GENERATOR;
        this.showAddForm = false;
      }
    });
  }

  private cancelForm(): void {
    this.showAddForm = false;
    this.formName = '';
    this.formDraw = '';
    this.formOutput = '';
  }

  @Builder
  summaryRow() {
    Row({ space: AppSpacing.sm }) {
      Column() {
        StatTile({
          label: '设备总数',
          value: `${this.snapshot.statistics.totalDevices}`,
          unit: '台',
          hint: '已接入控制网络',
          accentColor: AppColors.textPrimary
        })
      }
      .layoutWeight(1)

      Column() {
        StatTile({
          label: '运行中',
          value: `${this.snapshot.statistics.runningDevices}`,
          unit: '台',
          hint: '正在输出能力',
          accentColor: AppColors.success
        })
      }
      .layoutWeight(1)

      Column() {
        StatTile({
          label: '故障',
          value: `${this.snapshot.statistics.faultDevices}`,
          unit: '台',
          hint: this.snapshot.statistics.faultDevices > 0 ? '需要检修' : '状态良好',
          accentColor: this.snapshot.statistics.faultDevices > 0 ? AppColors.danger : AppColors.success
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
          label: '全部',
          selected: this.filter === 'all',
          onSelect: () => this.filter = 'all'
        })
        SelectorChip({
          label: '运行中',
          selected: this.filter === 'running',
          onSelect: () => this.filter = 'running'
        })
        SelectorChip({
          label: '待机',
          selected: this.filter === 'idle',
          onSelect: () => this.filter = 'idle'
        })
        SelectorChip({
          label: '故障',
          selected: this.filter === 'fault',
          onSelect: () => this.filter = 'fault'
        })
      }
    }
    .width('100%')
    .scrollable(ScrollDirection.Horizontal)
    .scrollBar(BarState.Off)
  }

  @Builder
  addDeviceForm() {
    AppCard({ elevated: true }) {
      Column({ space: AppSpacing.md }) {
        Row() {
          Text('接入新设备')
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
          Text('设备名称')
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
          TextInput({ text: this.formName, placeholder: '例如：备用发电机' })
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
          Text('设备类型')
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
          Scroll() {
            Row({ space: AppSpacing.sm }) {
              ForEach(DEVICE_TYPES, (type: DeviceType) => {
                SelectorChip({
                  label: Formatter.deviceTypeLabel(type),
                  selected: this.formType === type,
                  onSelect: () => this.formType = type
                })
              }, (type: DeviceType) => type)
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
            Text('运行功率 (W)')
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
            TextInput({ text: this.formDraw, placeholder: '0 - 5000' })
              .type(InputType.Number)
              .height(42)
              .fontSize(AppTypography.body)
              .fontColor(AppColors.textPrimary)
              .placeholderColor(AppColors.textMuted)
              .backgroundColor(AppColors.background)
              .borderRadius(AppRadius.md)
              .border({ width: 1, color: AppColors.border })
              .padding({ left: AppSpacing.md, right: AppSpacing.md })
              .onChange((value: string) => this.formDraw = value)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          if (this.formType === DeviceType.GENERATOR) {
            Column({ space: 6 }) {
              Text('输出功率 (W)')
                .fontSize(AppTypography.micro)
                .fontColor(AppColors.textMuted)
              TextInput({ text: this.formOutput, placeholder: '0 - 20000' })
                .type(InputType.Number)
                .height(42)
                .fontSize(AppTypography.body)
                .fontColor(AppColors.textPrimary)
                .placeholderColor(AppColors.textMuted)
                .backgroundColor(AppColors.background)
                .borderRadius(AppRadius.md)
                .border({ width: 1, color: AppColors.border })
                .padding({ left: AppSpacing.md, right: AppSpacing.md })
                .onChange((value: string) => this.formOutput = value)
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Top)

        Button('接入基地')
          .width('100%')
          .height(42)
          .fontSize(AppTypography.body)
          .fontColor(AppColors.onPrimary)
          .fontWeight(FontWeight.Medium)
          .backgroundColor(AppColors.primary)
          .borderRadius(AppRadius.md)
          .onClick(() => this.submitDevice())
      }
      .width('100%')
    }
  }

  @Builder
  deviceCard(device: Device) {
    AppCard() {
      Column({ space: AppSpacing.md }) {
        Row({ space: AppSpacing.md }) {
          Text(device.name.slice(0, 1))
            .width(38)
            .height(38)
            .textAlign(TextAlign.Center)
            .fontSize(AppTypography.section)
            .fontWeight(FontWeight.Bold)
            .fontColor(StatusPalette.deviceColor(device.status))
            .backgroundColor(StatusPalette.deviceSoft(device.status))
            .borderRadius(AppRadius.md)

          Column({ space: 2 }) {
            Text(device.name)
              .fontSize(AppTypography.section)
              .fontWeight(FontWeight.Medium)
              .fontColor(AppColors.textPrimary)
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
            Text(Formatter.deviceTypeLabel(device.type))
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          StatusPill({
            label: Formatter.deviceStatusLabel(device.status),
            toneColor: StatusPalette.deviceColor(device.status),
            toneBackground: StatusPalette.deviceSoft(device.status)
          })
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)

        Row() {
          Text('健康度')
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
          Blank()
          Text(`${Formatter.number(device.health, 0)}%`)
            .fontSize(AppTypography.micro)
            .fontColor(StatusPalette.healthColor(device.health))
        }
        .width('100%')

        ProgressBar({
          progress: device.health / 100,
          color: StatusPalette.healthColor(device.health),
          barHeight: 5
        })

        if (device.faultCode.length > 0) {
          Row({ space: AppSpacing.sm }) {
            Text('!')
              .width(16)
              .height(16)
              .textAlign(TextAlign.Center)
              .fontSize(10)
              .fontColor(AppColors.danger)
              .backgroundColor(AppColors.dangerSoft)
              .borderRadius(8)
            Text(device.faultCode)
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.danger)
              .layoutWeight(1)
          }
          .width('100%')
          .padding(AppSpacing.sm)
          .backgroundColor(AppColors.dangerSoft)
          .borderRadius(AppRadius.sm)
        }

        Row() {
          Text(`运行功率 ${Formatter.number(device.powerDrawWatts, 0)} W`)
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textSecondary)
          if (device.powerOutputWatts > 0) {
            Text(` · 输出 ${Formatter.number(device.powerOutputWatts, 0)} W`)
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.accent)
          }
        }
        .width('100%')

        if (device.status === DeviceStatus.OFFLINE) {
          Text('电力不足，设备处于离线保护状态')
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.warning)
            .width('100%')
            .padding(AppSpacing.sm)
            .backgroundColor(AppColors.warningSoft)
            .borderRadius(AppRadius.sm)
        }

        Divider()
          .color(AppColors.border)

        Row({ space: AppSpacing.md }) {
          Text(device.enabled ? '设备已启用' : '设备已停用')
            .fontSize(AppTypography.caption)
            .fontColor(AppColors.textSecondary)
          Toggle({ type: ToggleType.Switch, isOn: device.enabled })
            .selectedColor(AppColors.primary)
            .enabled(device.status !== DeviceStatus.FAULT)
            .onChange((isOn: boolean) => this.onToggle(device, isOn))

          Blank()

          if (
            device.status === DeviceStatus.FAULT ||
            device.health < SimulationConstants.DEVICE_MAINTENANCE_THRESHOLD
          ) {
            Text(device.status === DeviceStatus.FAULT ? '检修设备' : '维护设备')
              .fontSize(AppTypography.caption)
              .fontColor(AppColors.warning)
              .padding({
                left: AppSpacing.md,
                right: AppSpacing.md,
                top: AppSpacing.sm,
                bottom: AppSpacing.sm
              })
              .backgroundColor(AppColors.warningSoft)
              .borderRadius(AppRadius.pill)
              .onClick(() => this.onRepair(device))
          } else {
            Text(Formatter.timeAgo(device.lastUpdatedAt))
              .fontSize(AppTypography.micro)
              .fontColor(AppColors.textMuted)
          }
        }
        .width('100%')
        .alignItems(VerticalAlign.Center)
      }
      .width('100%')
    }
  }

  @Builder
  deviceList() {
    Column({ space: AppSpacing.xs }) {
      Row() {
        Text(this.filterLabel())
          .fontSize(AppTypography.section)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)
          .layoutWeight(1)
        Text(`${this.filteredDevices().length} 台`)
          .fontSize(AppTypography.caption)
          .fontColor(AppColors.textMuted)
      }
      .width('100%')
      .padding({ top: AppSpacing.sm })

      if (this.filteredDevices().length === 0) {
        AppCard() {
          EmptyState({
            title: '没有符合条件的设备',
            message: '切换筛选条件，或接入新的基地设备。',
            actionLabel: '查看全部设备',
            onAction: () => this.filter = 'all'
          })
        }
      } else {
        ForEach(this.filteredDevices(), (device: Device) => {
          this.deviceCard(device)
        }, (device: Device) => device.id)
      }
    }
    .width('100%')
  }

  build() {
    Scroll() {
      Column({ space: AppSpacing.lg }) {
        PageHeader({
          eyebrow: 'ARK // DEVICES',
          title: '设备中心',
          subtitle: '管理基地设备运行状态、健康度与故障检修',
          actionLabel: this.showAddForm ? '收起' : '新增',
          onAction: () => this.showAddForm = !this.showAddForm
        })

        if (this.loading) {
          LoadingState({ message: '正在读取设备状态' })
        } else {
          FeedbackBanner({
            message: this.feedback,
            success: this.feedbackSuccess,
            onDismiss: () => this.feedback = ''
          })
          this.summaryRow()
          if (this.showAddForm) {
            this.addDeviceForm()
          }
          this.filterChips()
          this.deviceList()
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
