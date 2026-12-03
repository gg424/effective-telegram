import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';

@Component
export struct EmptyState {
  glyph: string = '◇';
  title: string = '暂无数据';
  message: string = '';
  actionLabel: string = '';
  onAction: () => void = () => {
  };

  build() {
    Column({ space: AppSpacing.sm }) {
      Text(this.glyph)
        .fontSize(30)
        .fontColor(AppColors.textMuted)
      Text(this.title)
        .fontSize(AppTypography.section)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.textSecondary)
      if (this.message.length > 0) {
        Text(this.message)
          .fontSize(AppTypography.caption)
          .fontColor(AppColors.textMuted)
          .textAlign(TextAlign.Center)
          .lineHeight(18)
      }
      if (this.actionLabel.length > 0) {
        Text(this.actionLabel)
          .fontSize(AppTypography.caption)
          .fontColor(AppColors.primary)
          .padding({ left: AppSpacing.lg, right: AppSpacing.lg, top: AppSpacing.sm, bottom: AppSpacing.sm })
          .backgroundColor(AppColors.primarySoft)
          .borderRadius(AppRadius.pill)
          .margin({ top: AppSpacing.xs })
          .onClick(() => this.onAction())
      }
    }
    .width('100%')
    .padding({ top: 36, bottom: 36, left: AppSpacing.lg, right: AppSpacing.lg })
    .alignItems(HorizontalAlign.Center)
  }
}
