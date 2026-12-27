import { AbilityConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { SessionStore } from '../data/SessionStore';

export default class EntryAbility extends UIAbility {
  private static readonly DOMAIN: number = 0x1000;
  private static readonly TAG: string = 'SportsWorkbench';

  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    hilog.info(EntryAbility.DOMAIN, EntryAbility.TAG, 'Ability onCreate');
    void SessionStore.init(this.context);
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    hilog.info(EntryAbility.DOMAIN, EntryAbility.TAG, 'onWindowStageCreate');
    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(EntryAbility.DOMAIN, EntryAbility.TAG, 'loadContent failed: %{public}d', err.code);
      }
    });
  }

  onWindowStageDestroy(): void {
    hilog.info(EntryAbility.DOMAIN, EntryAbility.TAG, 'onWindowStageDestroy');
  }

  onForeground(): void {
    hilog.info(EntryAbility.DOMAIN, EntryAbility.TAG, 'onForeground');
  }

  onBackground(): void {
    hilog.info(EntryAbility.DOMAIN, EntryAbility.TAG, 'onBackground');
  }

  onDestroy(): void {
    hilog.info(EntryAbility.DOMAIN, EntryAbility.TAG, 'onDestroy');
  }
}
