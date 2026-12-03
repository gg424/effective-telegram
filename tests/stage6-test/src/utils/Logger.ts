import { hilog } from '@kit.PerformanceAnalysisKit';

const DOMAIN: number = 0x41524B;
const PREFIX: string = 'ArkSurvival';

export class Logger {
  static info(tag: string, message: string): void {
    hilog.info(DOMAIN, `${PREFIX}/${tag}`, '%{public}s', message);
  }

  static warn(tag: string, message: string): void {
    hilog.warn(DOMAIN, `${PREFIX}/${tag}`, '%{public}s', message);
  }

  static error(tag: string, message: string): void {
    hilog.error(DOMAIN, `${PREFIX}/${tag}`, '%{public}s', message);
  }
}
