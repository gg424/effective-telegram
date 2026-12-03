import { AppColors, AppSpacing, AppTypography } from '../../common/constants/AppTheme';

@Component
export struct LoadingState {
  message: string = '正在同步基地数据';

  build() {
    Column({ space: AppSpacing.md }) {
      LoadingProgress()
        .width(30)
        .height(30)
        .color(AppColors.primary)
      Text(this.message)
        .fontSize(AppTypography.caption)
        .fontColor(AppColors.textMuted)
        .letterSpacing(0.5)
    }
    .width('100%')
    .height(240)
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }
}
