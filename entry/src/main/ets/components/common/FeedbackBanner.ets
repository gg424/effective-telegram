import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';

@Component
export struct FeedbackBanner {
  message: string = '';
  success: boolean = true;
  onDismiss: () => void = () => {
  };

  build() {
    if (this.message.length > 0) {
      Row({ space: AppSpacing.sm }) {
        Circle({ width: 6, height: 6 })
          .fill(this.success ? AppColors.success : AppColors.danger)
        Text(this.message)
          .fontSize(AppTypography.caption)
          .fontColor(this.success ? AppColors.success : AppColors.danger)
          .layoutWeight(1)
          .maxLines(2)
        Text('×')
          .fontSize(AppTypography.section)
          .fontColor(AppColors.textMuted)
          .onClick(() => this.onDismiss())
      }
      .width('100%')
      .padding({
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.sm,
        bottom: AppSpacing.sm
      })
      .backgroundColor(this.success ? AppColors.successSoft : AppColors.dangerSoft)
      .borderRadius(AppRadius.md)
      .border({
        width: 1,
        color: this.success ? AppColors.success : AppColors.danger
      })
    }
  }
}
