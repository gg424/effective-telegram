import { AppColors } from '../../common/constants/AppTheme';

@Component
export struct ProgressBar {
  progress: number = 0;
  color: string = AppColors.primary;
  trackColor: string = AppColors.border;
  barHeight: number = 6;

  private fillWidth(): string {
    const ratio: number = Math.max(0, Math.min(1, this.progress));
    return `${ratio * 100}%`;
  }

  build() {
    Stack({ alignContent: Alignment.Start }) {
      Row()
        .width('100%')
        .height(this.barHeight)
        .backgroundColor(this.trackColor)
        .borderRadius(this.barHeight / 2)
      Row()
        .width(this.fillWidth())
        .height(this.barHeight)
        .backgroundColor(this.color)
        .borderRadius(this.barHeight / 2)
    }
    .width('100%')
    .height(this.barHeight)
  }
}
