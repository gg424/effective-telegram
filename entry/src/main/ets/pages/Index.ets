import { AppColors, AppRadius, AppSpacing, AppTypography } from '../common/constants/AppTheme';
import { ErrorState } from '../components/common/ErrorState';
import { LoadingState } from '../components/common/LoadingState';
import { StatusPill } from '../components/common/StatusPill';
import { ModuleKey, NavItem, navTitle, PRIMARY_NAV_ITEMS } from '../models/NavItem';
import { MockService } from '../services/MockService';
import { SimulationService } from '../services/SimulationService';
import { Logger } from '../utils/Logger';
import { DashboardPage } from './dashboard/DashboardPage';
import { DevicesPage } from './devices/DevicesPage';
import { AutomationPage } from './automation/AutomationPage';
import { EnvironmentPage } from './environment/EnvironmentPage';
import { ResourcesPage } from './resources/ResourcesPage';
import { EventsPage } from './events/EventsPage';
import { StatisticsPage } from './statistics/StatisticsPage';
import { DiagnosticsPage } from './diagnostics/DiagnosticsPage';
import { ProfilePage } from './profile/ProfilePage';

@Entry
@Component
struct Index {
  @State activeIndex: number = 0;
  @State overlayOpen: boolean = false;
  @State overlayKey: ModuleKey = ModuleKey.AUTOMATION;
  @State booting: boolean = true;
  @State bootError: string = '';
  private tabsController: TabsController = new TabsController();
  private dataService: MockService = MockService.getInstance();
  private pageActive: boolean = false;

  aboutToAppear(): void {
    this.pageActive = true;
    Logger.info('Shell', 'ARK SURVIVAL shell initialized');
    this.bootstrap();
  }

  onBackPress(): boolean {
    if (this.overlayOpen) {
      this.overlayOpen = false;
      return true;
    }
    return false;
  }

  aboutToDisappear(): void {
    this.pageActive = false;
    SimulationService.getInstance().stop();
  }

  private bootstrap(): void {
    this.booting = true;
    this.bootError = '';
    this.dataService.initialize().then(() => {
      if (!this.pageActive) {
        return;
      }
      this.booting = false;
      SimulationService.getInstance().start();
      Logger.info('Shell', 'Local database ready');
    }).catch((error: Error) => {
      if (!this.pageActive) {
        return;
      }
      this.booting = false;
      this.bootError = error.message;
      SimulationService.getInstance().stop();
      Logger.error('Shell', `Bootstrap failed: ${error.message}`);
    });
  }

  private primaryIndex(key: ModuleKey): number {
    for (let i = 0; i < PRIMARY_NAV_ITEMS.length; i++) {
      if (PRIMARY_NAV_ITEMS[i].key === key) {
        return i;
      }
    }
    return -1;
  }

  private openModule(key: ModuleKey): void {
    const index: number = this.primaryIndex(key);
    if (index >= 0) {
      this.overlayOpen = false;
      this.activeIndex = index;
      this.tabsController.changeIndex(index);
    } else {
      this.overlayKey = key;
      this.overlayOpen = true;
    }
  }

  @Builder
  bootLoading() {
    Column({ space: AppSpacing.lg }) {
      Text('A')
        .width(56)
        .height(56)
        .textAlign(TextAlign.Center)
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.onPrimary)
        .backgroundColor(AppColors.primary)
        .borderRadius(AppRadius.lg)
      Column({ space: AppSpacing.xs }) {
        Text('末日方舟')
          .fontSize(AppTypography.title)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)
        Text('ARK SURVIVAL // LOCAL DATA')
          .fontSize(AppTypography.micro)
          .letterSpacing(1.2)
          .fontColor(AppColors.textMuted)
      }
      LoadingState({ message: '正在打开本地数据库' })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(AppColors.background)
  }

  @Builder
  bootFailure() {
    Column() {
      Row({ space: AppSpacing.md }) {
        Text('A')
          .width(38)
          .height(38)
          .textAlign(TextAlign.Center)
          .fontSize(AppTypography.title)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.onPrimary)
          .backgroundColor(AppColors.primary)
          .borderRadius(AppRadius.md)
        Column({ space: 2 }) {
          Text('末日方舟')
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.textPrimary)
          Text('ARK SURVIVAL // BASE CONTROL')
            .fontSize(9)
            .letterSpacing(1.1)
            .fontColor(AppColors.textMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
      }
      .width('100%')
      .padding({ left: AppSpacing.page, right: AppSpacing.page })
      .height(62)
      .backgroundColor(AppColors.backgroundElevated)

      Divider()
        .color(AppColors.border)

      Column() {
        ErrorState({
          title: '本地数据库初始化失败',
          message: this.bootError,
          actionLabel: '重新连接',
          onAction: () => this.bootstrap()
        })
      }
      .layoutWeight(1)
      .width('100%')
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.background)
  }

  @Builder
  tabBarItem(item: NavItem, index: number) {
    Column({ space: 3 }) {
      Text(item.glyph)
        .width(26)
        .height(24)
        .textAlign(TextAlign.Center)
        .fontSize(AppTypography.caption)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.activeIndex === index ? AppColors.primary : AppColors.textMuted)
        .backgroundColor(this.activeIndex === index ? AppColors.primarySoft : Color.Transparent)
        .borderRadius(AppRadius.sm)

      Text(item.title)
        .fontSize(AppTypography.micro)
        .fontColor(this.activeIndex === index ? AppColors.primary : AppColors.textMuted)
        .fontWeight(this.activeIndex === index ? FontWeight.Medium : FontWeight.Normal)
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .padding({ top: AppSpacing.sm, bottom: AppSpacing.xs })
  }

  @Builder
  primaryContent(index: number) {
    if (index === 0) {
      DashboardPage({
        onNavigate: (key: ModuleKey) => this.openModule(key)
      })
    } else if (index === 1) {
      DevicesPage()
    } else if (index === 2) {
      EnvironmentPage()
    } else if (index === 3) {
      ResourcesPage()
    } else {
      ProfilePage({
        onNavigate: (key: ModuleKey) => this.openModule(key)
      })
    }
  }

  @Builder
  secondaryContent() {
    if (this.overlayKey === ModuleKey.AUTOMATION) {
      AutomationPage()
    } else if (this.overlayKey === ModuleKey.EVENTS) {
      EventsPage()
    } else if (this.overlayKey === ModuleKey.STATISTICS) {
      StatisticsPage()
    } else {
      DiagnosticsPage()
    }
  }

  @Builder
  secondaryOverlay() {
    Column() {
      Row({ space: AppSpacing.md }) {
        Text('‹')
          .width(34)
          .height(34)
          .textAlign(TextAlign.Center)
          .fontSize(26)
          .fontColor(AppColors.primary)
          .backgroundColor(AppColors.primarySoft)
          .borderRadius(AppRadius.md)
          .onClick(() => this.overlayOpen = false)

        Column({ space: 1 }) {
          Text(navTitle(this.overlayKey))
            .fontSize(AppTypography.body)
            .fontWeight(FontWeight.Medium)
            .fontColor(AppColors.textPrimary)
          Text('ARK // SECONDARY MODULE')
            .fontSize(8)
            .letterSpacing(1)
            .fontColor(AppColors.textMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        StatusPill({
          label: '二级模块',
          toneColor: AppColors.accent,
          toneBackground: AppColors.accentSoft
        })
      }
      .width('100%')
      .height(58)
      .padding({ left: AppSpacing.page, right: AppSpacing.page })
      .alignItems(VerticalAlign.Center)
      .backgroundColor(AppColors.backgroundElevated)

      Divider()
        .color(AppColors.border)

      Column() {
        this.secondaryContent()
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.background)
  }

  @Builder
  mainShell() {
    Column() {
      Row({ space: AppSpacing.md }) {
        Text('A')
          .width(38)
          .height(38)
          .textAlign(TextAlign.Center)
          .fontSize(AppTypography.title)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.onPrimary)
          .backgroundColor(AppColors.primary)
          .borderRadius(AppRadius.md)

        Column({ space: 2 }) {
          Text('末日方舟')
            .fontSize(17)
            .fontWeight(FontWeight.Bold)
            .fontColor(AppColors.textPrimary)
          Text('ARK SURVIVAL // BASE CONTROL')
            .fontSize(9)
            .letterSpacing(1.1)
            .fontColor(AppColors.textMuted)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        StatusPill({
          label: '本地持久化',
          toneColor: AppColors.success,
          toneBackground: AppColors.successSoft
        })
      }
      .width('100%')
      .height(62)
      .padding({ left: AppSpacing.page, right: AppSpacing.page })
      .backgroundColor(AppColors.backgroundElevated)
      .alignItems(VerticalAlign.Center)

      Divider()
        .color(AppColors.border)

      Tabs({ barPosition: BarPosition.End, controller: this.tabsController }) {
        ForEach(PRIMARY_NAV_ITEMS, (item: NavItem, index: number) => {
          TabContent() {
            this.primaryContent(index)
          }
          .tabBar(this.tabBarItem(item, index))
        }, (item: NavItem) => item.key)
      }
      .barMode(BarMode.Fixed)
      .barHeight(64)
      .barBackgroundColor(AppColors.backgroundElevated)
      .animationDuration(220)
      .onChange((index: number) => {
        this.activeIndex = index;
      })
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.background)
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      if (this.booting) {
        this.bootLoading()
      } else if (this.bootError.length > 0) {
        this.bootFailure()
      } else {
        this.mainShell()
        if (this.overlayOpen) {
          this.secondaryOverlay()
        }
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(AppColors.background)
  }
}
