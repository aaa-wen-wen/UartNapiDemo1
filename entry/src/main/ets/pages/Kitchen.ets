import router from '@ohos.router';
import { CatAnimation, CatState } from '../components/CatAnimation';
import { AIChatDialog, AIChatButton } from '../components/AIChatDialog';

interface DrinkItem {
  emoji: string;
  name: string;
  thirst: number;
  color: string;
  textColor: string;
}

@Entry
@Component
struct Kitchen {
  @State catState: CatState = CatState.NORMAL;
  @State thirstLevel: number = 60;
  @State interactionMessage: string = '';
  @State showDrinkEffect: boolean = false;
  @State showAIChat: boolean = false;

  private drinks: DrinkItem[] = [
    { emoji: '💧', name: '清水', thirst: 25, color: '#B2EBF2', textColor: '#00ACC1' },
    { emoji: '🥛', name: '牛奶', thirst: 35, color: '#FFF8E1', textColor: '#FF8F00' },
    { emoji: '☕', name: '咖啡', thirst: 15, color: '#EFEBE9', textColor: '#5D4037' },
    { emoji: '🍵', name: '茶', thirst: 20, color: '#DCEDC8', textColor: '#558B2F' },
    { emoji: '🍹', name: '果汁', thirst: 30, color: '#FFCCBC', textColor: '#E64A19' },
    { emoji: '🥤', name: '可乐', thirst: 22, color: '#FFEBEE', textColor: '#C62828' },
    { emoji: '🧃', name: '柠檬水', thirst: 28, color: '#F1F8E9', textColor: '#8BC34A' },
    { emoji: '🍼', name: '羊奶', thirst: 32, color: '#EFEBE9', textColor: '#6D4C41' },
  ];

  drink(drink: DrinkItem) {
    if (this.thirstLevel >= 100) {
      this.interactionMessage = '喵~ 不渴啦！🐱';
      return;
    }

    this.showDrinkEffect = true;
    this.thirstLevel = Math.min(100, this.thirstLevel + drink.thirst);
    this.interactionMessage = `喵~ 好喝的${drink.name}！${drink.emoji}`;

    setTimeout(() => {
      this.showDrinkEffect = false;
    }, 500);

    if (this.thirstLevel >= 100) {
      setTimeout(() => {
        this.interactionMessage = '喵~ 喝饱啦，好满足！💕';
      }, 1500);
    }
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column({ space: 0 }) {
        Stack({ alignContent: Alignment.TopStart }) {
          Column({ space: 0 }) {
            Row({ space: 0 }) {
              Text('🍵 厨房')
                .fontSize(24)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
            }
            .width('100%')
            .height(70)
            .justifyContent(FlexAlign.Center)
            .backgroundColor('#4CAF50')
          }
        }
        .width('100%')

        Stack({ alignContent: Alignment.Center }) {
          Column({ space: 10 }) {
            CatAnimation({ catState: $catState })
              .width(160)
              .height(120)
            
            Row({ space: 10 }) {
              Text('💧 口渴度')
                .fontSize(14)
                .fontColor('#757575')
              Text(`${Math.floor(this.thirstLevel)}%`)
                .fontSize(16)
                .fontColor(this.thirstLevel < 30 ? '#E53935' : this.thirstLevel < 70 ? '#FF9800' : '#4CAF50')
                .fontWeight(FontWeight.Bold)
            }

            Row({ space: 2 }) {
              ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], (index: number) => {
                Text('■')
                  .fontSize(12)
                  .fontColor(index < Math.floor(this.thirstLevel / 10) ? (index < 3 ? '#E53935' : index < 7 ? '#FF9800' : '#4CAF50') : '#E0E0E0')
              })
            }
            .width('100%')
            .padding({ left: 10, right: 10 })
            .justifyContent(FlexAlign.Center)
          }
        }
        .width('100%')
        .height(200)
        .backgroundColor('#DCEDC8')
        .margin({ top: 16, left: 16, right: 16 })
        .borderRadius(20)

        if (this.interactionMessage.length > 0) {
          Stack({ alignContent: Alignment.Center }) {
            Text(this.interactionMessage)
              .fontSize(16)
              .fontColor('#4CAF50')
              .fontWeight(FontWeight.Medium)
              .backgroundColor('#FFFFFF')
              .padding({ left: 15, right: 15, top: 8, bottom: 8 })
              .borderRadius(20)
              .scale({ x: this.showDrinkEffect ? 1.2 : 1, y: this.showDrinkEffect ? 1.2 : 1 })
          }
          .width('100%')
          .padding({ top: 15 })
        }

        Text('选择饮品')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#33691E')
          .width('100%')
          .padding({ left: 16, top: 20 })

        Grid() {
          ForEach(this.drinks, (drink: DrinkItem) => {
            GridItem() {
              Stack({ alignContent: Alignment.Center }) {
                Column({ space: 8 }) {
                  Text(drink.emoji)
                    .fontSize(36)
                    .onClick(() => {
                      this.drink(drink);
                    })
                  Text(drink.name)
                    .fontSize(13)
                    .fontColor(drink.textColor)
                    .fontWeight(FontWeight.Medium)
                  Text(`+${drink.thirst}`)
                    .fontSize(11)
                    .fontColor('#9E9E9E')
                }
              }
              .width('100%')
              .height(100)
              .backgroundColor(drink.color)
              .borderRadius(16)
            }
          })
        }
        .width('100%')
        .height(400)
        .columnsTemplate('1fr 1fr 1fr 1fr')
        .columnsGap(12)
        .rowsGap(12)
        .padding({ top: 10, left: 16, right: 16 })

        Button('🏠 回家')
          .width('80%')
          .height(45)
          .backgroundColor('#4CAF50')
          .fontColor(Color.White)
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .borderRadius(22)
          .onClick(() => {
            router.back();
          })
          .margin({ top: 10 })
      }
      .width('100%')
      .height('100%')
      .backgroundColor('#F1F8E9')

      Text('🍪').fontSize(20).opacity(0.2).position({ x: 30, y: 250 })
      Text('🧁').fontSize(18).opacity(0.25).position({ x: '85%', y: 400 })
      Text('🍩').fontSize(22).opacity(0.2).position({ x: 50, y: 600 })

      // ===== AI对话按钮 =====
      AIChatButton({ showDialog: $showAIChat })

      // ===== AI对话对话框 =====
      AIChatDialog({ showDialog: $showAIChat })
    }
    .width('100%')
    .height('100%')
  }
}