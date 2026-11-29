import router from '@ohos.router';
import { CatAnimation, CatState } from '../components/CatAnimation';
import { AIChatDialog, AIChatButton } from '../components/AIChatDialog';

interface ToyItem {
  emoji: string;
  name: string;
  energyCost: number;
  message: string;
}

@Entry
@Component
struct Playroom {
  @State catState: CatState = CatState.NORMAL;
  @State energyLevel: number = 70;
  @State interactionMessage: string = '';
  @State showPlayEffect: boolean = false;
  @State showAIChat: boolean = false;

  private toys: ToyItem[] = [
    { emoji: '🎾', name: '毛线球', energyCost: 15, message: '喵~ 追毛线球！' },
    { emoji: '🐭', name: '玩具老鼠', energyCost: 20, message: '喵~ 抓老鼠！' },
    { emoji: '🪶', name: '羽毛', energyCost: 12, message: '喵~ 羽毛好好玩！' },
    { emoji: '🎸', name: '逗猫棒', energyCost: 18, message: '喵~ 跳高高！' },
    { emoji: '🔔', name: '铃铛球', energyCost: 10, message: '喵~ 叮叮当！' },
    { emoji: '🧶', name: '猫薄荷', energyCost: 5, message: '喵~ 好舒服！' },
  ];

  playWithToy(toy: ToyItem) {
    if (this.energyLevel < toy.energyCost) {
      this.interactionMessage = '喵~ 太累了，想睡觉... 😿';
      return;
    }

    this.showPlayEffect = true;
    this.energyLevel = Math.max(0, this.energyLevel - toy.energyCost);
    this.catState = CatState.PLAYING;
    this.interactionMessage = `${toy.message} ${toy.emoji}`;

    setTimeout(() => {
      this.showPlayEffect = false;
      this.catState = CatState.NORMAL;
    }, 500);

    setTimeout(() => {
      if (this.energyLevel < 20) {
        this.interactionMessage = '喵~ 玩累了，想休息... 😴';
      }
    }, 2000);
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column({ space: 0 }) {
        Stack({ alignContent: Alignment.TopStart }) {
          Column({ space: 0 }) {
            Row({ space: 0 }) {
              Text('🎮 游戏室')
                .fontSize(24)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
            }
            .width('100%')
            .height(70)
            .justifyContent(FlexAlign.Center)
            .backgroundColor('#1E88E5')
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
        .backgroundColor('#E3F2FD')
        .margin({ top: 16, left: 16, right: 16 })
        .borderRadius(20)

        if (this.interactionMessage.length > 0) {
          Stack({ alignContent: Alignment.Center }) {
            Text(this.interactionMessage)
              .fontSize(16)
              .fontColor('#1E88E5')
              .fontWeight(FontWeight.Medium)
              .backgroundColor('#FFFFFF')
              .padding({ left: 15, right: 15, top: 8, bottom: 8 })
              .borderRadius(20)
              .scale({ x: this.showPlayEffect ? 1.2 : 1, y: this.showPlayEffect ? 1.2 : 1 })
          }
          .width('100%')
          .padding({ top: 15 })
        }

        Text('选择玩具')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#1565C0')
          .width('100%')
          .padding({ left: 16, top: 20 })

        Grid() {
          ForEach(this.toys, (toy: ToyItem) => {
            GridItem() {
              Stack({ alignContent: Alignment.Center }) {
                Column({ space: 8 }) {
                  Text(toy.emoji)
                    .fontSize(40)
                    .onClick(() => {
                      this.playWithToy(toy);
                    })
                  Text(toy.name)
                    .fontSize(13)
                    .fontColor('#1E88E5')
                    .fontWeight(FontWeight.Medium)
                  Text(`-${toy.energyCost}`)
                    .fontSize(11)
                    .fontColor('#9E9E9E')
                }
              }
              .width('100%')
              .height(120)
              .backgroundColor('#FFF')
              .borderRadius(16)
              .shadow({ radius: 4, color: 'rgba(30,136,229,0.15)', offsetX: 0, offsetY: 2 })
            }
          })
        }
        .width('100%')
        .height(300)
        .columnsTemplate('1fr 1fr 1fr')
        .columnsGap(12)
        .rowsGap(12)
        .padding({ top: 10, left: 16, right: 16 })

        Button('🏠 回家')
          .width('80%')
          .height(45)
          .backgroundColor('#1E88E5')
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
      .backgroundColor('#E3F2FD')

      Text('🎈').fontSize(24).opacity(0.2).position({ x: 30, y: 250 })
      Text('🎯').fontSize(20).opacity(0.25).position({ x: '85%', y: 350 })
      Text('🎲').fontSize(22).opacity(0.2).position({ x: 50, y: 550 })

      // ===== AI对话按钮 =====
      AIChatButton({ showDialog: $showAIChat })

      // ===== AI对话对话框 =====
      AIChatDialog({ showDialog: $showAIChat })
    }
    .width('100%')
    .height('100%')
  }
}