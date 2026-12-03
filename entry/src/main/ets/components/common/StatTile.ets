import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';

@Component
export struct StatTile {
  label: string = '';
  value: string = '--';
  unit: string = '';
  hint: string = '';
  accentColor: string = AppColors.textPrimary;

  build() {
    Column({ space: AppSpacing.xs }) {
      Text(this.label)
        .fontSize(AppTypography.micro)
        .fontColor(AppColors.textMuted)
        .letterSpacing(0.4)

      Row({ space: 3 }) {
        Text(this.value)
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.accentColor)
        if (this.unit.length > 0) {
          Text(this.unit)
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textSecondary)
            .margin({ top: 6 })
        }
      }
      .alignItems(VerticalAlign.Bottom)

      if (this.hint.length > 0) {
        Text(this.hint)
          .fontSize(AppTypography.micro)
          .fontColor(AppColors.textMuted)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
    }
    .alignItems(HorizontalAlign.Start)
    .width('100%')
    .padding(AppSpacing.md)
    .backgroundColor(AppColors.surface)
    .borderRadius(AppRadius.lg)
    .border({ width: 1, color: AppColors.border })
  }
}
