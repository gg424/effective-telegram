import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';

@Component
export struct PageHeader {
  eyebrow: string = 'ARK // MODULE';
  title: string = '';
  subtitle: string = '';
  actionLabel: string = '';
  onAction: () => void = () => {
  };

  build() {
    Column({ space: AppSpacing.xs }) {
      Text(this.eyebrow)
        .fontSize(AppTypography.micro)
        .fontColor(AppColors.primary)
        .letterSpacing(1.4)
        .fontWeight(FontWeight.Medium)

      Row() {
        Text(this.title)
          .fontSize(AppTypography.hero)
          .fontWeight(FontWeight.Bold)
          .fontColor(AppColors.textPrimary)
          .layoutWeight(1)

        if (this.actionLabel.length > 0) {
          Text(this.actionLabel)
            .fontSize(AppTypography.caption)
            .fontColor(AppColors.primary)
            .padding({
              left: AppSpacing.md,
              right: AppSpacing.md,
              top: AppSpacing.sm,
              bottom: AppSpacing.sm
            })
            .backgroundColor(AppColors.primarySoft)
            .borderRadius(AppRadius.pill)
            .onClick(() => this.onAction())
        }
      }
      .width('100%')
      .alignItems(VerticalAlign.Center)

      Text(this.subtitle)
        .fontSize(AppTypography.body)
        .fontColor(AppColors.textSecondary)
        .lineHeight(20)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
  }
}
