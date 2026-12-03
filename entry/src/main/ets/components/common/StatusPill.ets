import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';

@Component
export struct StatusPill {
  label: string = '--';
  toneColor: string = AppColors.textSecondary;
  toneBackground: string = AppColors.surfaceRaised;

  build() {
    Row({ space: AppSpacing.xs }) {
      Circle({ width: 5, height: 5 })
        .fill(this.toneColor)
      Text(this.label)
        .fontSize(AppTypography.micro)
        .fontColor(this.toneColor)
        .fontWeight(FontWeight.Medium)
    }
    .padding({ left: AppSpacing.sm, right: AppSpacing.sm, top: 4, bottom: 4 })
    .backgroundColor(this.toneBackground)
    .borderRadius(AppRadius.pill)
  }
}
