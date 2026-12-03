import { AppColors, AppRadius, AppSpacing } from '../../common/constants/AppTheme';

@Component
export struct AppCard {
  @BuilderParam content: () => void;
  contentPadding: number = AppSpacing.lg;
  elevated: boolean = false;

  build() {
    Column() {
      this.content()
    }
    .width('100%')
    .alignItems(HorizontalAlign.Start)
    .padding(this.contentPadding)
    .backgroundColor(this.elevated ? AppColors.surfaceRaised : AppColors.surface)
    .borderRadius(AppRadius.lg)
    .border({ width: 1, color: AppColors.border })
  }
}
