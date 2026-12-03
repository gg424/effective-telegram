import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';

@Component
export struct SectionHeader {
  title: string = '';
  subtitle: string = '';
  actionLabel: string = '';
  onAction: () => void = () => {
  };

  build() {
    Row() {
      Column({ space: 2 }) {
        Text(this.title)
          .fontSize(AppTypography.section)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)
        if (this.subtitle.length > 0) {
          Text(this.subtitle)
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (this.actionLabel.length > 0) {
        Text(this.actionLabel)
          .fontSize(AppTypography.caption)
          .fontColor(AppColors.primary)
          .padding({ left: AppSpacing.sm, right: AppSpacing.sm, top: AppSpacing.xs, bottom: AppSpacing.xs })
          .borderRadius(AppRadius.sm)
          .onClick(() => this.onAction())
      }
    }
    .width('100%')
    .alignItems(VerticalAlign.Center)
  }
}
