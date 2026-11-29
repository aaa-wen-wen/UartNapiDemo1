/**
 * 猫猫摄像头小图标 - 点击展开/收起摄像头面板（玻璃质感）
 */
@Component
export struct CameraIcon {
  @Link showCamera: boolean;

  build() {
    Stack({ alignContent: Alignment.Center }) {
      // 外层玻璃质感背景
      Circle()
        .width(50)
        .height(50)
        .fill(this.showCamera ? 'rgba(220, 38, 38, 0.4)' : 'rgba(76, 175, 80, 0.4)')
        .border({ width: 2, color: this.showCamera ? 'rgba(220, 38, 38, 0.6)' : 'rgba(76, 175, 80, 0.6)' })
        .shadow({ radius: 6, color: 'rgba(0, 0, 0, 0.15)', offsetX: 0, offsetY: 2 })

      // 高光层
      Circle()
        .width(46)
        .height(46)
        .fill('rgba(255, 255, 255, 0.2)')
        .borderRadius(50)

      if (this.showCamera) {
        // 激活状态脉冲效果
        Circle()
          .width(56)
          .height(56)
          .fill('transparent')
          .border({ width: 2, color: 'rgba(220, 38, 38, 0.4)' })
          .opacity(0.5)
      }

      Text(this.showCamera ? '⏹' : '📷')
        .fontSize(22)
        .fontColor(this.showCamera ? '#DC2626' : '#4CAF50')
    }
    .onClick(() => {
      this.showCamera = !this.showCamera;
    })
  }
}
