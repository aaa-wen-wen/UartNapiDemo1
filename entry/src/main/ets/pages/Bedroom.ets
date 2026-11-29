import router from '@ohos.router';
import { CatAnimation, CatState } from '../components/CatAnimation';
import { AIChatDialog, AIChatButton } from '../components/AIChatDialog';

@Entry
@Component
struct Bedroom {
  @State catState: CatState = CatState.NORMAL;
  @State energyLevel: number = 70;
  @State isSleeping: boolean = false;
  @State interactionMessage: string = '';
  @State showAIChat: boolean = false;

  sleep() {
    if (this.isSleeping) {
      this.interactionMessage = '喵~ 被吵醒了... 😾';
      this.isSleeping = false;
      this.catState = CatState.NORMAL;
      return;
    }

    if (this.energyLevel >= 100) {
      this.interactionMessage = '喵~ 我不困！精神满满！✨';
      return;
    }

    this.isSleeping = true;
    this.catState = CatState.SLEEPING;
    this.interactionMessage = '喵~ Zzz... 睡觉觉 💤';

    setTimeout(() => {
      this.energyLevel = Math.min(100, this.energyLevel + 40);
      this.isSleeping = false;
      this.catState = CatState.NORMAL;
      
      if (this.energyLevel >= 100) {
        this.interactionMessage = '喵~ 睡醒啦！精神百倍！🌟';
      } else {
        this.interactionMessage = '喵~ 睡了一觉，舒服！😌';
      }

      setTimeout(() => {
        this.interactionMessage = '';
      }, 3000);
    }, 3000);
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column({ space: 0 }) {
        Stack({ alignContent: Alignment.TopStart }) {
          Column({ space: 0 }) {
            Row({ space: 0 }) {
              Text('🛏️ 卧室')
                .fontSize(24)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
            }
            .width('100%')
            .height(70)
            .justifyContent(FlexAlign.Center)
            .backgroundColor('#7E57C2')
          }
        }
        .width('100%')

        Stack({ alignContent: Alignment.Center }) {
          Column({ space: 10 }) {
            CatAnimation({ catState: $catState })
              .width(160)
              .height(120)
            
            Row({ space: 10 }) {
              Text('⚡ 精力值')
                .fontSize(14)
                .fontColor('#757575')
              Text(`${Math.floor(this.energyLevel)}%`)
                .fontSize(16)
                .fontColor(this.energyLevel < 30 ? '#E53935' : this.energyLevel < 70 ? '#FF9800' : '#4CAF50')
                .fontWeight(FontWeight.Bold)
            }

            Row({ space: 2 }) {
              ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], (index: number) => {
                Text('■')
                  .fontSize(12)
                  .fontColor(index < Math.floor(this.energyLevel / 10) ? (index < 3 ? '#E53935' : index < 7 ? '#FF9800' : '#4CAF50') : '#E0E0E0')
              })
            }
            .width('100%')
            .padding({ left: 10, right: 10 })
            .justifyContent(FlexAlign.Center)
          }
        }
        .width('100%')
        .height(200)
        .backgroundColor('#EDE7F6')
        .margin({ top: 16, left: 16, right: 16 })
        .borderRadius(20)

        if (this.interactionMessage.length > 0) {
          Stack({ alignContent: Alignment.Center }) {
            Text(this.interactionMessage)
              .fontSize(16)
              .fontColor('#7E57C2')
              .fontWeight(FontWeight.Medium)
              .backgroundColor('#FFFFFF')
              .padding({ left: 15, right: 15, top: 8, bottom: 8 })
              .borderRadius(20)
          }
          .width('100%')
          .padding({ top: 15 })
        }

        Stack({ alignContent: Alignment.Center }) {
          Column({ space: 15 }) {
            Stack({ alignContent: Alignment.Center }) {
              Column({ space: 0 }) {
                Text(this.isSleeping ? '😴' : '🛏️')
                  .fontSize(60)
                  .onClick(() => {
                    this.sleep();
                  })
                  .opacity(this.isSleeping ? 0.7 : 1)
              }
            }
            .width(150)
            .height(150)
            .backgroundColor(this.isSleeping ? '#E1BEE7' : '#F3E5F5')
            .borderRadius(75)
            .shadow({ radius: 8, color: 'rgba(126,87,194,0.3)', offsetX: 0, offsetY: 4 })

            Text(this.isSleeping ? '💤 正在睡觉...' : '点击让猫咪睡觉')
              .fontSize(14)
              .fontColor('#7E57C2')
              .fontWeight(FontWeight.Medium)
          }
        }
        .width('100%')
        .padding({ top: 30 })

        Column({ space: 15 }) {
          Row({ space: 15 }) {
            Text('🌙').fontSize(28).opacity(0.5)
            Text('⭐').fontSize(24).opacity(0.4)
            Text('🌛').fontSize(26).opacity(0.5)
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)

          Text('晚安，做个好梦~ 🌙')
            .fontSize(14)
            .fontColor('#9575CD')
            .width('100%')
            .textAlign(TextAlign.Center)
        }
        .width('100%')
        .padding({ top: 30 })

        Button('🏠 回家')
          .width('80%')
          .height(45)
          .backgroundColor('#7E57C2')
          .fontColor(Color.White)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .borderRadius(22)
          .onClick(() => {
            router.back();
          })
          .margin({ top: 20 })

      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F3E5F5')

      Text('🌙').fontSize(24).opacity(0.2).position({ x: 30, y: 250 })
      Text('⭐').fontSize(20).opacity(0.25).position({ x: '85%', y: 350 })
      Text('💤').fontSize(22).opacity(0.2).position({ x: 50, y: 550 })
      Text('🌛').fontSize(18).opacity(0.25).position({ x: '75%', y: 600 })

      // ===== AI对话按钮 =====
      AIChatButton({ showDialog: $showAIChat })

      // ===== AI对话对话框 =====
      AIChatDialog({ showDialog: $showAIChat })
    }
    .width('100%')
    .height('100%')
  }
}