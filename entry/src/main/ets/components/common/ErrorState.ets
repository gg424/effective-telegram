import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';

@Component
export struct ErrorState {
  title: string = '操作失败';
  message: string = '';
  actionLabel: string = '重试';
  onAction: () => void = () => {
  };

  build() {
    Column({ space: AppSpacing.md }) {
      Text('!')
        .width(38)
        .height(38)
        .textAlign(TextAlign.Center)
        .fontSize(AppTypography.title)
        .fontWeight(FontWeight.Bold)
        .fontColor(AppColors.danger)
        .backgroundColor(AppColors.dangerSoft)
        .borderRadius(19)

      Text(this.title)
        .fontSize(AppTypography.section)
        .fontWeight(FontWeight.Medium)
        .fontColor(AppColors.textPrimary)

      Text(this.message)
        .fontSize(AppTypography.caption)
        .fontColor(AppColors.textMuted)
        .textAlign(TextAlign.Center)
        .lineHeight(19)
        .maxLines(4)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Text(this.actionLabel)
        .fontSize(AppTypography.caption)
        .fontColor(AppColors.danger)
        .padding({
          left: AppSpacing.lg,
          right: AppSpacing.lg,
          top: AppSpacing.sm,
          bottom: AppSpacing.sm
        })
        .backgroundColor(AppColors.dangerSoft)
        .borderRadius(AppRadius.pill)
        .margin({ top: AppSpacing.xs })
        .onClick(() => this.onAction())
    }
    .width('100%')
    .padding({ top: 40, bottom: 40, left: AppSpacing.xl, right: AppSpacing.xl })
    .alignItems(HorizontalAlign.Center)
  }
}
