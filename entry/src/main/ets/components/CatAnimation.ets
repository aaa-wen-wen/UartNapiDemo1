export enum CatState {
  NORMAL = 'normal',
  COLD = 'cold',
  HOT = 'hot',
  HUMID = 'humid',
  DRY = 'dry',
  HAPPY = 'happy',
  HUNGRY = 'hungry',
  SLEEPY = 'sleepy',
  SLEEPING = 'sleeping',
  PLAYING = 'playing'
}

export enum CatAction {
  STANDING = 'standing',
  SITTING = 'sitting',
  WALKING = 'walking',
  SLEEPING = 'sleeping',
  PLAYING = 'playing'
}

@Component
export struct CatAnimation {
  @Link catState: CatState;
  @Prop aiActionText: string = '';
  @Prop isCat: boolean = false;
  @State private catX: number = 0;
  @State private catY: number = 0;
  @State private blink: boolean = false;
  @State private breathe: number = 0;
  @State private touchCount: number = 0;
  @State private showHeart: boolean = false;
  @State private showActionText: string = '';
  @State private shiver: boolean = false;
  @State private sweat: boolean = false;
  @State private currentAction: CatAction = CatAction.STANDING;
  @State private facingRight: boolean = true;
  @State private walkFrame: number = 0;
  @State private isMoving: boolean = false;
  @State private tailWag: number = 0;
  @State private idleBounce: number = 0;
  @State private sparkleVisible: boolean = true;
  @State private purrFrame: number = 0;

  aboutToAppear(): void {
    this.startBlink();
    this.startBreathe();
    this.checkState();
    this.startWalkCycle();
    this.startTailWag();
    this.startIdleBounce();
    this.startSparkle();
  }

  startBlink(): void {
    const blinkTask = () => {
      this.blink = true;
      setTimeout(() => {
        this.blink = false;
      }, 150);
    };
    setInterval(blinkTask, 4000 + Math.random() * 2000);
  }

  startBreathe(): void {
    setInterval(() => {
      this.breathe = Math.sin(Date.now() / 1500) * 1.5;
    }, 30);
  }

  startWalkCycle(): void {
    setInterval(() => {
      if (this.currentAction === CatAction.WALKING) {
        this.walkFrame = (this.walkFrame + 1) % 8;
      }
    }, 75);
  }

  checkState(): void {
    setInterval(() => {
      if (this.catState === CatState.COLD) {
        this.shiver = true;
        this.sweat = false;
      } else if (this.catState === CatState.HOT) {
        this.sweat = true;
        this.shiver = false;
      } else {
        this.shiver = false;
        this.sweat = false;
      }

      if (this.catState === CatState.HAPPY) {
        this.purrFrame = Math.sin(Date.now() / 50) * 1.5;
      } else {
        this.purrFrame = 0;
      }
    }, 50);
  }

  startTailWag(): void {
    setInterval(() => {
      const speed = this.catState === CatState.HAPPY ? 200 : 350;
      const amplitude = this.catState === CatState.HAPPY ? 5 :
        (this.catState === CatState.SLEEPY ? 1.5 : 3);
      this.tailWag = Math.sin(Date.now() / speed) * amplitude;
    }, 50);
  }

  startIdleBounce(): void {
    setInterval(() => {
      if ((this.currentAction === CatAction.STANDING ||
           this.currentAction === CatAction.SITTING) && !this.isMoving) {
        const period = this.currentAction === CatAction.SITTING ? 1200 : 800;
        this.idleBounce = Math.abs(Math.sin(Date.now() / period)) * 2;
      } else {
        this.idleBounce = 0;
      }
    }, 50);
  }

  startSparkle(): void {
    setInterval(() => {
      this.sparkleVisible = !this.sparkleVisible;
    }, 350 + Math.random() * 200);
  }

  onTouchCat(): void {
    if (this.isMoving) return;

    this.touchCount++;
    this.showHeart = true;
    this.currentAction = CatAction.PLAYING;

    setTimeout(() => {
      this.showHeart = false;
    }, 1200);

    if (this.touchCount >= 3) {
      this.touchCount = 0;
      this.catState = CatState.HAPPY;
      this.showActionText = '好开心! 🥰';
      setTimeout(() => {
        this.catState = CatState.NORMAL;
        this.showActionText = '';
        this.currentAction = CatAction.STANDING;
      }, 4000);
    } else {
      this.showActionText = '汪~ 摸摸我~ 🐾';
      setTimeout(() => {
        this.showActionText = '';
        this.currentAction = CatAction.STANDING;
      }, 2000);
    }
  }

  onTouchArea(event: TouchEvent): void {
    if (this.isMoving) return;

    const touchX = event.touches[0].x;
    const touchY = event.touches[0].y;

    const catCenterX = this.catX + 45;
    const catCenterY = this.catY + 55;

    const dx = touchX - catCenterX;
    const dy = touchY - catCenterY;
    const distance = Math.sqrt(dx * dx + dy * dy);

    if (distance < 80) {
      this.onTouchCat();
    } else {
      this.turnAndMove(touchX, touchY);
    }
  }

  turnAndMove(targetX: number, targetY: number): void {
    const catCenterX = this.catX + 45;
    const dx = targetX - catCenterX;

    if (dx > 10 && !this.facingRight) {
      this.facingRight = true;
      setTimeout(() => {
        this.moveToPosition(targetX, targetY);
      }, 150);
    } else if (dx < -10 && this.facingRight) {
      this.facingRight = false;
      setTimeout(() => {
        this.moveToPosition(targetX, targetY);
      }, 150);
    } else {
      this.moveToPosition(targetX, targetY);
    }
  }

  moveToPosition(targetX: number, targetY: number): void {
    this.isMoving = true;
    this.currentAction = CatAction.WALKING;
    this.showActionText = '走啦~ 🐾';

    const moveStep = () => {
      const currentCenterX = this.catX + 45;
      const currentCenterY = this.catY + 55;
      const moveDx = targetX - currentCenterX;
      const moveDy = targetY - currentCenterY;
      const moveDistance = Math.sqrt(moveDx * moveDx + moveDy * moveDy);

      if (moveDistance > 10) {
        const speed = 4;
        this.catX += (moveDx / moveDistance) * speed;
        this.catY += (moveDy / moveDistance) * speed;
        this.catX = Math.max(-70, Math.min(this.catX, 270));
        this.catY = Math.max(-50, Math.min(this.catY, 300));
        setTimeout(moveStep, 16);
      } else {
        this.isMoving = false;
        this.currentAction = CatAction.STANDING;
        this.showActionText = '';
      }
    };
    moveStep();
  }

  // 🎨 柴犬配色方案（默认）
  getMainColor(): string {
    return this.isCat ? '#8899AA' : '#D4845A';
  }

  getDarkColor(): string {
    return this.isCat ? '#5D6D7E' : '#8B5E3C';
  }

  getLightColor(): string {
    return this.isCat ? '#B8C5D0' : '#F5DEB3';
  }

  getAccentColor(): string {
    return this.isCat ? '#A09080' : '#C4916A';
  }

  getPawColor(): string {
    return this.isCat ? '#D0D6DC' : '#FFF8F0';
  }

  getWhiteColor(): string {
    return '#FFFFFF';
  }

  getNoseColor(): string {
    return this.isCat ? '#B0A0A0' : '#3D2B1F';
  }

  getBlushColor(): string {
    return this.isCat ? '#C0A8A0' : '#F0C0B0';
  }

  getInnerEarColor(): string {
    return '#D8C0C0';
  }

  getMouthColor(): string {
    return this.isCat ? '#4A3830' : '#5C3A28';
  }

  getEyeSparkleColor(): string {
    return '#FFFFFF';
  }

  getTailMainColor(): string {
    return this.isCat ? '#8899AA' : '#D4845A';
  }

  getTailDarkColor(): string {
    return this.isCat ? '#6B7D8E' : '#A0704E';
  }

  getTailTipColor(): string {
    return this.isCat ? '#B8C5D0' : '#FFF8F0';
  }

  getCollarColor(): string {
    return this.isCat ? '#4A6FA5' : '#E53935';
  }

  getBellColor(): string {
    return '#F0C040';
  }

  getEyeColor(): string {
    return this.isCat ? '#E87820' : '#3B2F2F';
  }

  @Builder
  pixel(color: string): void {
    Column() {
    }
    .width(10)
    .height(10)
    .backgroundColor(color)
    .borderRadius(1)
  }

  // ===== 像素柴犬（9列×11行） =====
  @Builder
  buildFluffyCat() {
    Column({ space: 0 }) {
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel('transparent')
        this.pixel(this.getDarkColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getDarkColor())
        this.pixel('transparent')
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getInnerEarColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getInnerEarColor())
        this.pixel('transparent')
        this.pixel(this.getInnerEarColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getInnerEarColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel('transparent')
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.blink ? this.getLightColor() : this.getEyeColor())
        this.pixel(this.getEyeSparkleColor())
        this.pixel(this.blink ? this.getLightColor() : this.getEyeColor())
        this.pixel(this.getEyeSparkleColor())
        this.pixel(this.blink ? this.getLightColor() : this.getEyeColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
      }
      Row({ space: 0 }) {
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getBlushColor())
        this.pixel(this.getNoseColor())
        this.pixel(this.getNoseColor())
        this.pixel(this.getNoseColor())
        this.pixel(this.getBlushColor())
        this.pixel(this.getLightColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getPawColor())
        this.pixel(this.getMouthColor())
        this.pixel(this.getPawColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getPawColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getPawColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getPawColor())
        this.pixel(this.getPawColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getPawColor())
        this.pixel(this.getPawColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel('transparent')
        this.pixel('transparent')
      }
    }
  }

  @Builder
  buildCat() {
    Row({ space: 12 }) {
      Column({ space: 0 }) {
        if (this.showHeart) {
          Row({ space: 5 }) {
            Text('❤️').fontSize(16).opacity(0.8)
            Text('❤️').fontSize(12).opacity(0.6)
          }
          .width('100%')
          .justifyContent(FlexAlign.Center)
          .margin({ bottom: 3 })
        }

        Stack({ alignContent: Alignment.Center }) {
          Column() {
            Ellipse()
              .width(85)
              .height(12)
              .fill('#000000')
              .opacity(0.1)
          }
          .width(90)
          .height(15)
          .hitTestBehavior(HitTestMode.None)
          .position({ x: 0, y: 100 })

          Column({ space: 0 }) {
            if (this.currentAction === CatAction.SITTING) {
              this.buildCatSitting()
            } else if (this.currentAction === CatAction.WALKING) {
              this.buildCatWalking()
            } else if (this.currentAction === CatAction.SLEEPING) {
              this.buildCatSleeping()
            } else if (this.currentAction === CatAction.PLAYING) {
              this.buildCatPlaying()
            } else {
              this.buildFluffyCat()
            }
          }

          // 尾巴
          if (this.currentAction !== CatAction.SLEEPING) {
            Column({ space: 0 }) {
              Ellipse()
                .width(14).height(6)
                .fill(this.getTailMainColor()).opacity(0.9)
              Ellipse()
                .width(11).height(6)
                .fill(this.getTailDarkColor()).opacity(0.7)
              Ellipse()
                .width(8).height(5)
                .fill(this.getTailTipColor()).opacity(0.9)
            }
            .hitTestBehavior(HitTestMode.None)
            .position({
              x: this.facingRight ? -12 : 76,
              y: 70 + this.tailWag
            })
          }

          // 红色项圈
          if (this.currentAction !== CatAction.SLEEPING) {
            Column()
              .width(50)
              .height(3)
              .backgroundColor(this.getCollarColor())
              .borderRadius(1)
              .hitTestBehavior(HitTestMode.None)
              .position({ x: 20, y: 78 })
          }

          // 金色铃铛
          if (this.currentAction !== CatAction.SLEEPING) {
            Stack({ alignContent: Alignment.Center }) {
              Circle()
                .width(9).height(9)
                .fill(this.getBellColor())
              Circle()
                .width(3).height(3)
                .fill('#F57F17')
            }
            .hitTestBehavior(HitTestMode.None)
            .position({ x: 40, y: 80 })
          }

          // 眼睛高光
          if (!this.blink && this.sparkleVisible) {
            Circle()
              .width(3).height(3)
              .fill('#FFFFFF').opacity(0.9)
              .hitTestBehavior(HitTestMode.None)
              .position({ x: 24, y: 40 })
            Circle()
              .width(3).height(3)
              .fill('#FFFFFF').opacity(0.9)
              .hitTestBehavior(HitTestMode.None)
              .position({ x: 52, y: 40 })
          }
        }
      }

      Column({ space: 8 }) {
        if (this.catState === CatState.COLD) {
          Column({ space: 4 }) {
            Text('🥶').fontSize(24)
            Text('好冷').fontSize(12).fontColor('#42A5F5').fontWeight(FontWeight.Medium)
            Text('发抖中...').fontSize(10).fontColor('#64B5F6')
          }
        } else if (this.catState === CatState.HOT) {
          Column({ space: 4 }) {
            Text('😰').fontSize(24)
            Text('好热').fontSize(12).fontColor('#EF5350').fontWeight(FontWeight.Medium)
            Text('流汗中...').fontSize(10).fontColor('#FF8A80')
          }
        } else if (this.catState === CatState.HUNGRY) {
          Column({ space: 4 }) {
            Text('😋').fontSize(24)
            Text('饿了').fontSize(12).fontColor('#FF7043').fontWeight(FontWeight.Medium)
            Text('想吃东西').fontSize(10).fontColor('#FFAB91')
          }
        } else if (this.catState === CatState.SLEEPY) {
          Column({ space: 4 }) {
            Text('😴').fontSize(24)
            Text('困了').fontSize(12).fontColor('#7E57C2').fontWeight(FontWeight.Medium)
            Text('想睡觉').fontSize(10).fontColor('#CE93D8')
          }
        } else if (this.catState === CatState.HAPPY) {
          Column({ space: 4 }) {
            Text('😊').fontSize(24)
            Text('开心').fontSize(12).fontColor('#FFD54F').fontWeight(FontWeight.Medium)
            Text('心情很好').fontSize(10).fontColor('#FFE082')
          }
        } else {
          Column({ space: 4 }) {
            Text(this.isCat ? '🐱' : '🐕').fontSize(24)
            Text('舒适').fontSize(12).fontColor('#4CAF50').fontWeight(FontWeight.Medium)
            Text('一切正常').fontSize(10).fontColor('#81C784')
          }
        }

        if (this.showActionText !== '') {
          Text(this.showActionText)
            .fontSize(11)
            .fontColor('#FF6B6B')
            .backgroundColor('rgba(255,255,255,0.9)')
            .padding({ left: 10, right: 10, top: 5, bottom: 5 })
            .borderRadius(12)
            .margin({ top: 5 })
        }
      }
      .width(80)
      .margin({ top: 20 })
    }
  }

  @Builder
  buildCatShadow() {
    Column({ space: 0 }) {
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel('transparent')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('transparent')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('transparent')
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
        this.pixel('#424242')
      }
    }
  }

  // ===== 坐姿柴犬 =====
  @Builder
  buildCatSitting() {
    Column({ space: 0 }) {
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel('transparent')
        this.pixel(this.getDarkColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getDarkColor())
        this.pixel('transparent')
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getInnerEarColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getInnerEarColor())
        this.pixel('transparent')
        this.pixel(this.getInnerEarColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getInnerEarColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel('transparent')
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.blink ? this.getLightColor() : this.getEyeColor())
        this.pixel(this.getEyeSparkleColor())
        this.pixel(this.blink ? this.getLightColor() : this.getEyeColor())
        this.pixel(this.getEyeSparkleColor())
        this.pixel(this.blink ? this.getLightColor() : this.getEyeColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
      }
      Row({ space: 0 }) {
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getBlushColor())
        this.pixel(this.getNoseColor())
        this.pixel(this.getNoseColor())
        this.pixel(this.getNoseColor())
        this.pixel(this.getBlushColor())
        this.pixel(this.getLightColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getPawColor())
        this.pixel(this.getMouthColor())
        this.pixel(this.getPawColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getPawColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getPawColor())
        this.pixel('transparent')
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel('transparent')
        this.pixel('transparent')
        this.pixel('transparent')
      }
    }
  }

  // ===== 行走柴犬 =====
  @Builder
  buildCatWalking() {
    Column({ space: 0 }) {
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel('transparent')
        this.pixel(this.getDarkColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getDarkColor())
        this.pixel('transparent')
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getInnerEarColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getInnerEarColor())
        this.pixel('transparent')
        this.pixel(this.getInnerEarColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getInnerEarColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel('transparent')
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getEyeColor())
        this.pixel(this.getEyeSparkleColor())
        this.pixel(this.getEyeColor())
        this.pixel(this.getEyeSparkleColor())
        this.pixel(this.getEyeColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
      }
      Row({ space: 0 }) {
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getBlushColor())
        this.pixel(this.getNoseColor())
        this.pixel(this.getNoseColor())
        this.pixel(this.getNoseColor())
        this.pixel(this.getBlushColor())
        this.pixel(this.getLightColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getPawColor())
        this.pixel(this.getMouthColor())
        this.pixel(this.getPawColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
      }
      if (this.walkFrame === 0 || this.walkFrame === 4) {
        Row({ space: 0 }) {
          this.pixel('transparent')
          this.pixel(this.getPawColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getPawColor())
          this.pixel('transparent')
        }
      } else if (this.walkFrame === 1 || this.walkFrame === 5) {
        Row({ space: 0 }) {
          this.pixel(this.getDarkColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getPawColor())
          this.pixel('transparent')
        }
      } else if (this.walkFrame === 2 || this.walkFrame === 6) {
        Row({ space: 0 }) {
          this.pixel(this.getPawColor())
          this.pixel(this.getPawColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getPawColor())
          this.pixel('transparent')
        }
      } else {
        Row({ space: 0 }) {
          this.pixel(this.getDarkColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getMainColor())
          this.pixel(this.getPawColor())
          this.pixel('transparent')
        }
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel('transparent')
        this.pixel('transparent')
      }
    }
  }

  // ===== 睡觉柴犬 =====
  @Builder
  buildCatSleeping() {
    Column({ space: 0 }) {
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel('transparent')
        this.pixel(this.getDarkColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getDarkColor())
        this.pixel('transparent')
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getInnerEarColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getInnerEarColor())
        this.pixel('transparent')
        this.pixel(this.getInnerEarColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getInnerEarColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel('transparent')
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel('#BDBDBD')
        this.pixel('#E0E0E0')
        this.pixel('#BDBDBD')
        this.pixel('#E0E0E0')
        this.pixel('#BDBDBD')
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
      }
      Row({ space: 0 }) {
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getBlushColor())
        this.pixel(this.getNoseColor())
        this.pixel(this.getNoseColor())
        this.pixel(this.getNoseColor())
        this.pixel(this.getBlushColor())
        this.pixel(this.getLightColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getPawColor())
        this.pixel('transparent')
        this.pixel(this.getPawColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getPawColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
      }
      Row({ space: 0 }) {
        this.pixel(this.getPawColor())
        this.pixel(this.getPawColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getPawColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel('transparent')
        this.pixel('transparent')
      }
    }
  }

  // ===== 玩耍柴犬 =====
  @Builder
  buildCatPlaying() {
    Column({ space: 0 }) {
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel(this.getInnerEarColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getInnerEarColor())
        this.pixel('transparent')
        this.pixel('transparent')
        this.pixel('transparent')
        this.pixel(this.getInnerEarColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getInnerEarColor())
      }
      Row({ space: 0 }) {
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
        this.pixel('transparent')
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
      }
      Row({ space: 0 }) {
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel('transparent')
        this.pixel('transparent')
        this.pixel('transparent')
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
      }
      Row({ space: 0 }) {
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getEyeColor())
        this.pixel(this.getEyeSparkleColor())
        this.pixel('transparent')
        this.pixel(this.getEyeSparkleColor())
        this.pixel(this.getEyeColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
      }
      Row({ space: 0 }) {
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getBlushColor())
        this.pixel(this.getPawColor())
        this.pixel(this.getPawColor())
        this.pixel(this.getPawColor())
        this.pixel(this.getBlushColor())
        this.pixel(this.getLightColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getPawColor())
        this.pixel(this.getMouthColor())
        this.pixel(this.getPawColor())
        this.pixel(this.getMouthColor())
        this.pixel(this.getPawColor())
        this.pixel(this.getLightColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel(this.getPawColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
      }
      Row({ space: 0 }) {
        this.pixel(this.getPawColor())
        this.pixel(this.getPawColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getLightColor())
        this.pixel(this.getMainColor())
        this.pixel(this.getPawColor())
        this.pixel(this.getPawColor())
        this.pixel('transparent')
      }
      Row({ space: 0 }) {
        this.pixel('transparent')
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel(this.getDarkColor())
        this.pixel('transparent')
      }
    }
  }

  build() {
    Column() {
      Stack() {
        Column() {
          Text(' ')
            .width('100%')
            .layoutWeight(1)
        }
        .onTouch((event: TouchEvent) => {
          if (event.type === TouchType.Down) {
            this.onTouchArea(event);
          }
        })

        Column() {
          this.buildCat()
        }
        .translate({
          x: this.catX + (this.shiver ? Math.sin(Date.now() / 30) * 5 : 0) + this.purrFrame,
          y: this.catY + this.breathe + this.idleBounce + (this.currentAction === CatAction.WALKING ? Math.sin(this.walkFrame * Math.PI / 4) * 3 : 0)
        })
        .scale({ x: this.facingRight ? 1 : -1, y: 1 })

        Column() {
          Text(this.showActionText)
            .fontSize(13)
            .fontColor('#FF6B6B')
            .fontWeight(FontWeight.Medium)
            .visibility(this.showActionText !== '' ? Visibility.Visible : Visibility.None)
        }
        .position({ x: '22%', y: 390 })

        Column() {
          Text(this.aiActionText)
            .fontSize(14)
            .fontColor('#FF8A65')
            .fontWeight(FontWeight.Medium)
            .padding({ left: 12, right: 12, top: 6, bottom: 6 })
            .backgroundColor('rgba(255,255,255,0.92)')
            .borderRadius(14)
            .shadow({ radius: 4, color: '#00000020', offsetX: 0, offsetY: 2 })
            .visibility(this.aiActionText !== '' ? Visibility.Visible : Visibility.None)
        }
        .position({ x: '20%', y: 340 })

        if (this.catState === CatState.COLD) {
          Row({ space: 12 }) {
            Text('❄️').fontSize(14).opacity(0.7)
            Text('❄️').fontSize(10).opacity(0.5)
            Text('❄️').fontSize(12).opacity(0.6)
          }
          .position({ x: '28%', y: 310 })
          .animation({ duration: 800, iterations: -1, curve: Curve.EaseInOut })
        }

        if (this.catState === CatState.HOT) {
          Row({ space: 12 }) {
            Text('💧').fontSize(12).opacity(0.7)
            Text('💧').fontSize(8).opacity(0.5)
          }
          .position({ x: '58%', y: 320 })
          .animation({ duration: 600, iterations: -1, curve: Curve.EaseInOut })
        }

        if (this.catState === CatState.HUNGRY) {
          Text('🍖')
            .fontSize(14)
            .opacity(0.8)
            .position({ x: '62%', y: 310 })
            .animation({ duration: 1200, iterations: -1, curve: Curve.EaseInOut })
        }

        if (this.catState === CatState.HAPPY) {
          Row({ space: 12 }) {
            Text('✨').fontSize(12).opacity(0.8)
            Text('✨').fontSize(8).opacity(0.6)
          }
          .position({ x: '28%', y: 300 })
          .animation({ duration: 1000, iterations: -1, curve: Curve.EaseInOut })
        }
      }
      .width('100%')
      .height('100%')
    }
    .width('100%')
    .height('100%')
  }
}
