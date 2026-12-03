import { AppColors, AppRadius, AppSpacing, AppTypography } from '../../common/constants/AppTheme';

@Component
export struct SelectorChip {
  label: string = '';
  selected: boolean = false;
  onSelect: () => void = () => {
  };

  build() {
    Text(this.label)
      .fontSize(AppTypography.caption)
      .fontColor(this.selected ? AppColors.onPrimary : AppColors.textSecondary)
      .fontWeight(this.selected ? FontWeight.Medium : FontWeight.Normal)
      .padding({ left: AppSpacing.md, right: AppSpacing.md, top: AppSpacing.sm, bottom: AppSpacing.sm })
      .backgroundColor(this.selected ? AppColors.primary : AppColors.surface)
      .borderRadius(AppRadius.pill)
      .border({ width: 1, color: this.selected ? AppColors.primary : AppColors.border })
      .onClick(() => this.onSelect())
  }
}
