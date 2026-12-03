import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';

@Component
export struct SettingsRow {
  glyph: string = '';
  title: string = '';
  subtitle: string = '';
  value: string = '';
  chevron: boolean = true;
  onPress: () => void = () => {
  };

  build() {
    Row({ space: AppSpacing.md }) {
      if (this.glyph.length > 0) {
        Text(this.glyph)
          .width(34)
          .height(34)
          .textAlign(TextAlign.Center)
          .fontSize(AppTypography.body)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.primary)
          .backgroundColor(AppColors.primarySoft)
          .borderRadius(AppRadius.md)
      }

      Column({ space: 2 }) {
        Text(this.title)
          .fontSize(AppTypography.body)
          .fontColor(AppColors.textPrimary)
          .fontWeight(FontWeight.Medium)
        if (this.subtitle.length > 0) {
          Text(this.subtitle)
            .fontSize(AppTypography.micro)
            .fontColor(AppColors.textMuted)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (this.value.length > 0) {
        Text(this.value)
          .fontSize(AppTypography.caption)
          .fontColor(AppColors.textSecondary)
      }

      if (this.chevron) {
        Text('›')
          .fontSize(20)
          .fontColor(AppColors.textMuted)
      }
    }
    .width('100%')
    .padding({ top: AppSpacing.md, bottom: AppSpacing.md })
    .alignItems(VerticalAlign.Center)
    .onClick(() => this.onPress())
  }
}
