import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';

@Component
export struct ActionTile {
  glyph: string = '·';
  title: string = '';
  subtitle: string = '';
  accentColor: string = AppColors.primary;
  onPress: () => void = () => {
  };

  build() {
    Column({ space: AppSpacing.sm }) {
      Text(this.glyph)
        .width(34)
        .height(34)
        .textAlign(TextAlign.Center)
        .fontSize(AppTypography.body)
        .fontWeight(FontWeight.Bold)
        .fontColor(this.accentColor)
        .backgroundColor(AppColors.surfaceRaised)
        .borderRadius(AppRadius.md)

      Column({ space: 2 }) {
        Text(this.title)
          .fontSize(AppTypography.body)
          .fontWeight(FontWeight.Medium)
          .fontColor(AppColors.textPrimary)
        Text(this.subtitle)
          .fontSize(AppTypography.micro)
          .fontColor(AppColors.textMuted)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(AppSpacing.md)
    .backgroundColor(AppColors.surface)
    .borderRadius(AppRadius.lg)
    .border({ width: 1, color: AppColors.border })
    .onClick(() => this.onPress())
  }
}
