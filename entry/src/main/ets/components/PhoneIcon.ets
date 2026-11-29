import router from '@ohos.router';

@Component
export struct PhoneIcon {
  build() {
    Stack({ alignContent: Alignment.Center }) {
      Circle()
        .width(50)
        .height(50)
        .fill('rgba(0, 188, 212, 0.35)')
        .border({ width: 2, color: 'rgba(0, 188, 212, 0.55)' })
        .shadow({ radius: 6, color: 'rgba(0, 0, 0, 0.15)', offsetX: 0, offsetY: 2 })

      Circle()
        .width(46)
        .height(46)
        .fill('rgba(255, 255, 255, 0.2)')
        .borderRadius(50)

      Text('✦')
        .fontSize(24)
        .fontColor('#006064')
    }
    .onClick(() => {
      router.pushUrl({ url: 'pages/NetworkConfig' });
    })
  }
}
