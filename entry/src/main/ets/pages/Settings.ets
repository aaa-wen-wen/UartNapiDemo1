import router from '@ohos.router';
import { CatAnimation, CatState } from '../components/CatAnimation';
import { speechService, VOICE_OPTIONS } from '../services/SpeechService';

@Entry
@Component
struct Settings {
  @State autoRotate: boolean = true;
  @State showEffects: boolean = true;
  @State soundEnabled: boolean = true;
  @State updateInterval: number = 2;
  @State catState: CatState = CatState.NORMAL;
  @State selectedVoice: string = speechService.getVoice();

  aboutToAppear(): void {
    this.selectedVoice = speechService.getVoice();
  }

  getVoiceName(index: number): string {
    if (index === 0) {
      return '活泼女声';
    } else if (index === 1) {
      return '青年男声';
    } else if (index === 2) {
      return '温柔女声';
    }
    return '成熟男声';
  }

  build() {
    Column({ space: 0 }) {
      Row({ space: 0 }) {
        Text('⚙️ 设置')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
      }
      .width('100%')
      .padding(20)
      .backgroundColor('#FAFAFA')
      
      Stack({ alignContent: Alignment.Center }) {
        Column({ space: 0 }) {
          CatAnimation({ catState: $catState })
            .width(200)
            .height(150)
        }
      }
      .backgroundColor('#FCE4EC')
      .borderRadius(20)
      .padding(20)
      .margin({ top: 16, left: 16, right: 16 })
      
      Column({ space: 0 }) {
        Text('显示设置')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .width('100%')
          .padding({ left: 20, top: 15 })
        
        Column({ space: 0 }) {
          Row({ space: 0 }) {
            Text('自动旋转')
              .fontSize(15)
              .fontColor('#333333')
              .width('60%')
              .padding(15)
            
            Column({ space: 0 }) {
              Toggle({ type: ToggleType.Switch, isOn: this.autoRotate })
                .selectedColor('#3498DB')
                .switchPointColor(Color.White)
                .backgroundColor('#E0E0E0')
                .onChange((isOn: boolean) => {
                  this.autoRotate = isOn;
                })
            }
            .width('40%')
            .justifyContent(FlexAlign.End)
            .padding(15)
          }
          
          Row({ space: 0 }) {
            ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], (index: number) => {
              Circle()
                .width(3)
                .height(3)
                .fill('#E0E0E0')
            })
          }
          .width('100%')
          .padding({ left: 15, right: 15 })
          
          Row({ space: 0 }) {
            Text('特效显示')
              .fontSize(15)
              .fontColor('#333333')
              .width('60%')
              .padding(15)
            
            Column({ space: 0 }) {
              Toggle({ type: ToggleType.Switch, isOn: this.showEffects })
                .selectedColor('#3498DB')
                .switchPointColor(Color.White)
                .backgroundColor('#E0E0E0')
                .onChange((isOn: boolean) => {
                  this.showEffects = isOn;
                })
            }
            .width('40%')
            .justifyContent(FlexAlign.End)
            .padding(15)
          }
        }
        .width('100%')
      }
      .backgroundColor(Color.White)
      .borderRadius(16)
      .margin({ top: 16, left: 16, right: 16 })
      
      Column({ space: 0 }) {
        Text('声音设置')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .width('100%')
          .padding({ left: 20, top: 15 })
        
        Row({ space: 0 }) {
          Text('音效开关')
            .fontSize(15)
            .fontColor('#333333')
            .width('60%')
            .padding(15)
          
          Column({ space: 0 }) {
            Toggle({ type: ToggleType.Switch, isOn: this.soundEnabled })
              .selectedColor('#3498DB')
              .switchPointColor(Color.White)
              .backgroundColor('#E0E0E0')
              .onChange((isOn: boolean) => {
                this.soundEnabled = isOn;
              })
          }
          .width('40%')
          .justifyContent(FlexAlign.End)
          .padding(15)
        }

        // 音色选择
        Text('TTS语音音色')
          .fontSize(15)
          .fontColor('#333333')
          .fontWeight(FontWeight.Medium)
          .width('100%')
          .padding({ left: 20, top: 10 })

        ForEach(VOICE_OPTIONS, (voice: string, index: number) => {
          Row({ space: 10 }) {
            Text(this.getVoiceName(index))
              .fontSize(14)
              .fontColor(this.selectedVoice === voice ? '#3498DB' : '#666666')
              .fontWeight(this.selectedVoice === voice ? FontWeight.Bold : FontWeight.Normal)
            Blank()
            Text(this.selectedVoice === voice ? '✔' : '○')
              .fontSize(16)
              .fontColor(this.selectedVoice === voice ? '#3498DB' : '#CCCCCC')
          }
          .width('100%')
          .height(36)
          .padding({ left: 20, right: 20 })
          .onClick(() => {
            this.selectedVoice = voice;
            speechService.setVoice(voice);
          })
        }, (voice: string) => voice)
      }
      .backgroundColor(Color.White)
      .borderRadius(16)
      .margin(16)

      Column({ space: 0 }) {
        Text('更新间隔')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .width('100%')
          .padding({ left: 20, top: 15 })
        
        Text(`当前间隔: ${this.updateInterval} 秒`)
          .fontSize(14)
          .fontColor('#666666')
          .padding({ left: 20, top: 5 })
        
        Slider({ value: this.updateInterval, min: 1, max: 10, step: 1, style: SliderStyle.OutSet })
          .blockColor('#3498DB')
          .trackColor('#E0E0E0')
          .selectedColor('#3498DB')
          .onChange((value: number) => {
            this.updateInterval = value;
          })
          .width('90%')
          .padding(15)
      }
      .backgroundColor(Color.White)
      .borderRadius(16)
      .margin(16)
      
      Column({ space: 0 }) {
        Text('通信设置')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .width('100%')
          .padding({ left: 20, top: 15 })

        Row({ space: 0 }) {
          Text('网络通信配置')
            .fontSize(15)
            .fontColor('#333333')
            .padding(15)

          Blank()

          Text('→')
            .fontSize(16)
            .fontColor('#999999')
            .padding(15)
        }
        .width('100%')
        .onClick(() => {
          router.pushUrl({ url: 'pages/NetworkConfig' });
        })
      }
      .backgroundColor(Color.White)
      .borderRadius(16)
      .margin({ top: 16, left: 16, right: 16 })

      Column({ space: 0 }) {
        Text('关于')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#333333')
          .width('100%')
          .padding({ left: 20, top: 15 })
        
        Text('应用名称：赛博宠物办')
          .fontSize(14)
          .fontColor('#666666')
          .padding({ left: 20, top: 5 })
        
        Text('版本号：1.0.0')
          .fontSize(14)
          .fontColor('#666666')
          .padding({ left: 20, top: 3 })
        
        Text('开发者：CyberPet Team')
          .fontSize(14)
          .fontColor('#666666')
          .padding({ left: 20, top: 3, bottom: 15 })
      }
      .backgroundColor(Color.White)
      .borderRadius(16)
      .margin(16)
      
      Button('🏠 返回主页')
        .width('80%')
        .height(45)
        .backgroundColor('#3498DB')
        .fontColor(Color.White)
        .borderRadius(22)
        .onClick(() => {
          router.back();
        })
        .margin({ top: 20 })
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F5F5F5')
  }
}