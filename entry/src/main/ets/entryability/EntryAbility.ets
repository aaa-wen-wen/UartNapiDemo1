import { AbilityConstant, ConfigurationConstant, UIAbility, Want, abilityAccessCtrl, Permissions, PermissionRequestResult } from '@kit.AbilityKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';

const DOMAIN = 0x0000;

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET);
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onCreate');
    // 应用启动时请求敏感权限
    this.requestPermissions();
  }

  /**
   * 运行时请求麦克风和相机权限
   * SC3568HA 板子必须在代码中动态申请，module.json5 的声明不够
   */
  private requestPermissions(): void {
    const atManager: abilityAccessCtrl.AtManager = abilityAccessCtrl.createAtManager();
    const perms: Permissions[] = [
      'ohos.permission.MICROPHONE' as Permissions,
      'ohos.permission.CAMERA' as Permissions
    ];

    atManager.requestPermissionsFromUser(this.context, perms).then(
      (result: PermissionRequestResult) => {
        let allGranted: boolean = true;
        for (let i = 0; i < result.authResults.length; i++) {
          if (result.authResults[i] !== 0) { // 0 = GRANTED
            allGranted = false;
            hilog.warn(DOMAIN, 'testTag', '权限被拒绝: index=%{public}d code=%{public}d',
              i, result.authResults[i]);
          }
        }
        if (allGranted) {
          hilog.info(DOMAIN, 'testTag', '%{public}s', '所有权限已授予');
        } else {
          hilog.warn(DOMAIN, 'testTag', '%{public}s', '部分权限未授予，麦克风可能不可用');
        }
      }).catch((err: BusinessError) => {
        hilog.error(DOMAIN, 'testTag', '请求权限失败: %{public}s', JSON.stringify(err));
      });
  }

  onDestroy(): void {
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    // Main window is created, set main page for this ability
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageCreate');

    windowStage.loadContent('pages/Index', (err) => {
      if (err.code) {
        hilog.error(DOMAIN, 'testTag', 'Failed to load the content. Cause: %{public}s', JSON.stringify(err));
        return;
      }
      hilog.info(DOMAIN, 'testTag', 'Succeeded in loading the content.');

      // 设置不熄屏
      windowStage.getMainWindow().then((mainWindow) => {
        mainWindow.setWindowKeepScreenOn(true).then(() => {
          hilog.info(DOMAIN, 'testTag', '%{public}s', 'Keep screen on enabled');
        }).catch((err: Error) => {
          hilog.error(DOMAIN, 'testTag', 'Failed to keep screen on: %{public}s', JSON.stringify(err));
        });
      }).catch((err: Error) => {
        hilog.error(DOMAIN, 'testTag', 'Failed to get main window: %{public}s', JSON.stringify(err));
      });
    });
  }

  onWindowStageDestroy(): void {
    // Main window is destroyed, release UI related resources
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onWindowStageDestroy');
  }

  onForeground(): void {
    // Ability has brought to foreground
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onForeground');
  }

  onBackground(): void {
    // Ability has back to background
    hilog.info(DOMAIN, 'testTag', '%{public}s', 'Ability onBackground');
  }
}
