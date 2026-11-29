import router from '@ohos.router';
import { CatAnimation, CatState } from '../components/CatAnimation';
import { AIChatDialog, AIChatButton } from '../components/AIChatDialog';

interface FoodItem {
  emoji: string;
  name: string;
  hunger: number;
  color: string;
  textColor: string;
}

@Entry
@Component
struct DiningRoom {
  @State catState: CatState = CatState.NORMAL;
  @State hungerLevel: number = 50;
  @State interactionMessage: string = '';
  @State showFoodEffect: boolean = false;
  @State showAIChat: boolean = false;

  private foods: FoodItem[] = [
    { emoji: '🐟', name: '小鱼干', hunger: 30, color: '#FFF3E0', textColor: '#E65100' },
    { emoji: '🍖', name: '鸡腿', hunger: 40, color: '#FFECB3', textColor: '#FF8F00' },
    { emoji: '🥩', name: '牛肉', hunger: 35, color: '#FFCCBC', textColor: '#E64A19' },
    { emoji: '🦐', name: '虾', hunger: 25, color: '#B2EBF2', textColor: '#00ACC1' },
    { emoji: '🍤', name: '虾仁', hunger: 28, color: '#DCEDC8', textColor: '#558B2F' },
    { emoji: '🐔', name: '鸡胸肉', hunger: 32, color: '#FFE0B2', textColor: '#FF6F00' },
    { emoji: '🐙', name: '章鱼', hunger: 20, color: '#E1BEE7', textColor: '#7B1FA2' },
    { emoji: '🦑', name: '鱿鱼', hunger: 22, color: '#C5E1A5', textColor: '#689F38' },
  ];

  feedCat(food: FoodItem) {
    if (this.hungerLevel >= 100) {
      this.interactionMessage = '喵~ 我已经吃饱啦！🍽️';
      return;
    }

    this.showFoodEffect = true;
    this.hungerLevel = Math.min(100, this.hungerLevel + food.hunger);
    this.interactionMessage = `喵~ 好吃的${food.name}！${food.emoji}`;
    
    setTimeout(() => {
      this.showFoodEffect = false;
    }, 500);

    if (this.hungerLevel >= 100) {
      setTimeout(() => {
        this.interactionMessage = '喵~ 吃饱啦，心满意足！💕';
      }, 1500);
    }
  }

  build() {
    Stack({ alignContent: Alignment.TopStart }) {
      Column({ space: 0 }) {
        Stack({ alignContent: Alignment.TopStart }) {
          Column({ space: 0 }) {
            Row({ space: 0 }) {
              Text('🍽️ 餐厅')
                .fontSize(24)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
            }
            .width('100%')
            .height(70)
            .justifyContent(FlexAlign.Center)
            .backgroundColor('#FF9800')
          }
        }
        .width('100%')

        Stack({ alignContent: Alignment.Center }) {
          Column({ space: 10 }) {
            CatAnimation({ catState: $catState })
              .width(160)
              .height(120)
            
            Row({ space: 10 }) {
              Text('🍚 饱腹度')
                .fontSize(14)
                .fontColor('#757575')
              Text(`${Math.floor(this.hungerLevel)}%`)
                .fontSize(16)
                .fontColor(this.hungerLevel < 30 ? '#E53935' : this.hungerLevel < 70 ? '#FF9800' : '#4CAF50')
                .fontWeight(FontWeight.Bold)
            }

            Row({ space: 2 }) {
              ForEach([0, 1, 2, 3, 4, 5, 6, 7, 8, 9], (index: number) => {
                Text('■')
                  .fontSize(12)
                  .fontColor(index < Math.floor(this.hungerLevel / 10) ? (index < 3 ? '#E53935' : index < 7 ? '#FF9800' : '#4CAF50') : '#E0E0E0')
              })
            }
            .width('100%')
            .padding({ left: 10, right: 10 })
            .justifyContent(FlexAlign.Center)
          }
        }
        .width('100%')
        .height(200)
        .backgroundColor('#FFF8E1')
        .margin({ top: 16, left: 16, right: 16 })
        .borderRadius(20)

        if (this.interactionMessage.length > 0) {
          Stack({ alignContent: Alignment.Center }) {
            Text(this.interactionMessage)
              .fontSize(16)
              .fontColor('#E65100')
              .fontWeight(FontWeight.Medium)
              .backgroundColor('#FFFFFF')
              .padding({ left: 15, right: 15, top: 8, bottom: 8 })
              .borderRadius(20)
              .scale({ x: this.showFoodEffect ? 1.2 : 1, y: this.showFoodEffect ? 1.2 : 1 })
          }
          .width('100%')
          .padding({ top: 15 })
        }

        Text('选择食物')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor('#5D4037')
          .width('100%')
          .padding({ left: 16, top: 20 })

        Grid() {
          ForEach(this.foods, (food: FoodItem) => {
            GridItem() {
              Stack({ alignContent: Alignment.Center }) {
                Column({ space: 8 }) {
                  Text(food.emoji)
                    .fontSize(36)
                    .onClick(() => {
                      this.feedCat(food);
                    })
                  Text(food.name)
                    .fontSize(13)
                    .fontColor(food.textColor)
                    .fontWeight(FontWeight.Medium)
                  Text(`+${food.hunger}`)
                    .fontSize(11)
                    .fontColor('#9E9E9E')
                }
              }
              .width('100%')
              .height(100)
              .backgroundColor(food.color)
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
          .backgroundColor('#FF9800')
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
      .backgroundColor('#FFF3E0')

      Text('🍞').fontSize(20).opacity(0.2).position({ x: 30, y: 250 })
      Text('🥛').fontSize(18).opacity(0.25).position({ x: '85%', y: 400 })
      Text('🍳').fontSize(22).opacity(0.2).position({ x: 50, y: 600 })

      // ===== AI对话按钮 =====
      AIChatButton({ showDialog: $showAIChat })

      // ===== AI对话对话框 =====
      AIChatDialog({ showDialog: $showAIChat })
    }
    .width('100%')
    .height('100%')
  }
}