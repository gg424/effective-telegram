import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { AppColors } from '../common/constants/AppTheme';
import { MockService } from '../services/MockService';
import { SimulationService } from '../services/SimulationService';
import { Logger } from '../utils/Logger';

const TAG: string = 'EntryAbility';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_DARK);
    const dataService: MockService = MockService.getInstance();
    dataService.setContext(this.context);
    dataService.initialize().then(() => {
      SimulationService.getInstance().start();
    }).catch((error: Error) => {
      Logger.error(TAG, `数据库预初始化失败：${error.message}`);
    });
    Logger.info(TAG, 'Ability onCreate');
  }

  onDestroy(): void {
    SimulationService.getInstance().stop();
    Logger.info(TAG, 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        Logger.error(TAG, `Failed to load main page: ${JSON.stringify(err)}`);
        return;
      }

      Logger.info(TAG, 'Main page loaded');
      const mainWindow: window.Window = windowStage.getMainWindowSync();
      mainWindow.setWindowBackgroundColor(AppColors.background);
      mainWindow.setWindowSystemBarProperties({
        statusBarColor: AppColors.backgroundElevated,
        statusBarContentColor: '#E9F2FC',
        navigationBarColor: AppColors.backgroundElevated,
        navigationBarContentColor: '#E9F2FC'
      }).catch(() => {
        Logger.warn(TAG, 'System bar styling is not available on this device');
      });
    });
  }

  onWindowStageDestroy(): void {
    SimulationService.getInstance().stop();
    Logger.info(TAG, 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    if (MockService.getInstance().isInitialized()) {
      SimulationService.getInstance().start();
    }
    Logger.info(TAG, 'Ability onForeground');
  }

  onBackground(): void {
    SimulationService.getInstance().stop();
    Logger.info(TAG, 'Ability onBackground');
  }
}
