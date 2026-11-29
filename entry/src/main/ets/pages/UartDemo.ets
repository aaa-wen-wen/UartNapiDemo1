import uart  from 'libentry.so';
import promptAction from '@ohos.promptAction';
import router from '@ohos.router';

@Entry
@Component
struct UartDemo {
  @State devicePath: string = '/dev/ttyS3';
  @State baudRate: number = 115200;
  @State sendData: string = 'Hello UART';
  @State receivedData: string = '';
  @State isUartOpened: boolean = false;
  @State timeoutMs: number = 1000;
  @State logMessages: string[] = [];

  // 字符串转Uint8Array的替代方案
  stringToUint8Array(str: string): Uint8Array {
    const arr = new Uint8Array(str.length);
    for (let i = 0; i < str.length; i++) {
      arr[i] = str.charCodeAt(i);
    }
    return arr;
  }

  // Uint8Array转字符串的替代方案
  uint8ArrayToString(array: Uint8Array): string {
    let result = '';
    for (let i = 0; i < array.length; i++) {
      result += String.fromCharCode(array[i]);
    }
    return result;
  }

  // 添加日志
  addLog(message: string) {
    const timestamp = new Date().toLocaleTimeString();
    this.logMessages.push(`[${timestamp}] ${message}`);
    // 保持日志最多50条
    if (this.logMessages.length > 50) {
      this.logMessages = this.logMessages.slice(-50);
    }
  }

  // 打开串口
  openUart() {
    try {
      this.addLog(`调用 openUart("${this.devicePath}", ${this.baudRate})...`);
      this.addLog(`uart类型=${typeof uart}, openUart类型=${typeof uart.openUart}`);
      const success = uart.openUart(this.devicePath, this.baudRate);
      this.isUartOpened = success;
      if (success) {
        this.addLog(`串口打开成功: ${this.devicePath}, 波特率: ${this.baudRate}`);
        promptAction.showToast({ message: '串口打开成功', duration: 2000 });
      } else {
        this.addLog('串口打开失败（返回false）');
        promptAction.showToast({ message: '串口打开失败', duration: 2000 });
      }
    } catch (error) {
      let errStr = '';
      errStr += `name=${(error as Error).name}`;
      errStr += ` message=${(error as Error).message}`;
      try { errStr += ` stack=${(error as Error).stack}`; } catch (e) {}
      try { errStr += ` keys=${JSON.stringify(Object.keys(error))}`; } catch (e) {}
      try { errStr += ` toString=${String(error)}`; } catch (e) {}
      this.addLog(`异常详情: ${errStr}`);
      promptAction.showToast({ message: '打开串口异常', duration: 3000 });
    }
  }

  // 关闭串口
  closeUart() {
    try {
      uart.closeUart();
      this.isUartOpened = false;
      this.addLog('串口已关闭');
      promptAction.showToast({ message: '串口已关闭', duration: 2000 });
    } catch (error) {
      this.addLog(`关闭串口异常: ${error.message}`);
      promptAction.showToast({ message: '关闭串口异常', duration: 2000 });
    }
  }

  // 发送数据
  sendUartData() {
    if (!this.isUartOpened) {
      promptAction.showToast({ message: '请先打开串口', duration: 2000 });
      return;
    }

    if (!this.sendData) {
      promptAction.showToast({ message: '请输入要发送的数据', duration: 2000 });
      return;
    }

    try {
      // 使用替代方案将字符串转换为Uint8Array
      const dataArray = this.stringToUint8Array(this.sendData);

      const success = uart.writeData(dataArray);
      if (success) {
        this.addLog(`发送数据: ${this.sendData}`);
        promptAction.showToast({ message: '数据发送成功', duration: 2000 });
      } else {
        this.addLog('数据发送失败');
        promptAction.showToast({ message: '数据发送失败', duration: 2000 });
      }
    } catch (error) {
      this.addLog(`发送数据异常: ${error.message}`);
      promptAction.showToast({ message: '发送数据异常', duration: 2000 });
    }
  }

  // 发送16进制数据
  sendHexData() {
    if (!this.isUartOpened) {
      promptAction.showToast({ message: '请先打开串口', duration: 2000 });
      return;
    }

    const hexString = this.sendData.replace(/\s/g, '');
    if (!hexString) {
      promptAction.showToast({ message: '请输入16进制数据', duration: 2000 });
      return;
    }

    // 验证16进制格式
    if (!/^[0-9A-Fa-f]+$/.test(hexString) || hexString.length % 2 !== 0) {
      promptAction.showToast({ message: '16进制数据格式错误', duration: 2000 });
      return;
    }

    try {
      // 将16进制字符串转换为Uint8Array
      const dataArray = new Uint8Array(hexString.length / 2);
      for (let i = 0; i < hexString.length; i += 2) {
        dataArray[i / 2] = parseInt(hexString.substr(i, 2), 16);
      }

      const success = uart.writeData(dataArray);
      if (success) {
        this.addLog(`发送16进制数据: ${hexString}`);
        promptAction.showToast({ message: '16进制数据发送成功', duration: 2000 });
      } else {
        this.addLog('16进制数据发送失败');
        promptAction.showToast({ message: '16进制数据发送失败', duration: 2000 });
      }
    } catch (error) {
      this.addLog(`发送16进制数据异常: ${error.message}`);
      promptAction.showToast({ message: '发送16进制数据异常', duration: 2000 });
    }
  }

  // 发送带回车换行的数据（用于AT指令）
  sendDataWithCRLF() {
    if (!this.isUartOpened) {
      promptAction.showToast({ message: '请先打开串口', duration: 2000 });
      return;
    }

    if (!this.sendData) {
      promptAction.showToast({ message: '请输入要发送的数据', duration: 2000 });
      return;
    }

    try {
      // 在数据末尾添加回车换行
      const dataWithCRLF = this.sendData + '\r\n';
      const dataArray = this.stringToUint8Array(dataWithCRLF);

      const success = uart.writeData(dataArray);
      if (success) {
        this.addLog(`发送数据(带回车换行): ${this.sendData}`);
        promptAction.showToast({ message: '数据发送成功', duration: 2000 });
      } else {
        this.addLog('数据发送失败');
        promptAction.showToast({ message: '数据发送失败', duration: 2000 });
      }
    } catch (error) {
      this.addLog(`发送数据异常: ${error.message}`);
      promptAction.showToast({ message: '发送数据异常', duration: 2000 });
    }
  }

  // 读取数据
  readUartData() {
    if (!this.isUartOpened) {
      promptAction.showToast({ message: '请先打开串口', duration: 2000 });
      return;
    }

    try {
      const dataArray = uart.readData(this.timeoutMs);
      if (dataArray.length > 0) {
        // 使用替代方案将数据转换为字符串
        const textData = this.uint8ArrayToString(dataArray);

        // 同时显示16进制格式
        const hexData = Array.from(dataArray)
          .map(byte => byte.toString(16).padStart(2, '0').toUpperCase())
          .join(' ');

        this.receivedData = `文本格式:\n${textData}\n\n16进制格式:\n${hexData}\n\n数据长度: ${dataArray.length}字节`;
        this.addLog(`接收到数据: ${dataArray.length}字节`);
      } else {
        this.receivedData = '未接收到数据（读取超时）';
        this.addLog('读取数据超时，未接收到数据');
      }
    } catch (error) {
      this.addLog(`读取数据异常: ${error.message}`);
      promptAction.showToast({ message: '读取数据异常', duration: 2000 });
    }
  }

  // 自动读取数据
  startAutoRead() {
    if (!this.isUartOpened) {
      promptAction.showToast({ message: '请先打开串口', duration: 2000 });
      return;
    }

    this.addLog('开始自动读取数据...');
    // 这里可以设置定时器自动读取数据
    setInterval(() => {
      this.readUartData();
    }, this.timeoutMs);
  }

  // 清空接收数据
  clearReceivedData() {
    this.receivedData = '';
    this.addLog('清空接收数据');
  }

  // 清空日志
  clearLog() {
    this.logMessages = [];
    this.addLog('清空日志');
  }

  // 快速测试指令
  sendTestCommand(command: string) {
    this.sendData = command;
    this.sendDataWithCRLF();
  }

  build() {
    Column({ space: 12 }) {
      // 标题 + 返回按钮
      Row({ space: 8 }) {
        Button('← 返回')
          .fontSize(14)
          .backgroundColor('#607D8B')
          .fontColor(Color.White)
          .borderRadius(8)
          .onClick(() => router.back())
        Blank()
        Text('UART串口通信Demo')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
      }
      .width('90%')
      .margin({ top: 20 })

      // 串口配置区域
      Text('串口配置').fontSize(18).fontWeight(FontWeight.Medium).width('90%')
        .textAlign(TextAlign.Start)

      Row({ space: 10 }) {
        Text('设备路径:').fontSize(16).width('30%')
        TextInput({ placeholder: '如: /dev/ttyS3', text: this.devicePath })
          .layoutWeight(1)
          .onChange((value: string) => {
            this.devicePath = value;
          })
      }.width('90%')

      Row({ space: 10 }) {
        Text('波特率:').fontSize(16).width('30%')
        TextInput({ placeholder: '如: 115200', text: this.baudRate.toString() })
          .layoutWeight(1)
          .onChange((value: string) => {
            const rate = parseInt(value);
            if (!isNaN(rate)) {
              this.baudRate = rate;
            }
          })
      }.width('90%')

      Row({ space: 10 }) {
        Button(this.isUartOpened ? '关闭串口' : '打开串口')
          .onClick(() => {
            if (this.isUartOpened) {
              this.closeUart();
            } else {
              this.openUart();
            }
          })
          .backgroundColor(this.isUartOpened ? Color.Red : Color.Green)
          .fontColor(Color.White)
          .layoutWeight(1)

        Text(`状态: ${this.isUartOpened ? '已打开' : '未打开'}`)
          .fontSize(14)
          .fontColor(this.isUartOpened ? Color.Green : Color.Red)
          .layoutWeight(1)
      }.width('90%')

      // 发送数据区域
      Text('发送数据').fontSize(18).fontWeight(FontWeight.Medium).width('90%')
        .textAlign(TextAlign.Start)

      TextInput({ placeholder: '输入要发送的文本或16进制数据', text: this.sendData })
        .width('90%')
        .height(60)
        .onChange((value: string) => {
          this.sendData = value;
        })

      Row({ space: 10 }) {
        Button('发送文本')
          .onClick(() => this.sendUartData())
          .layoutWeight(1)
          .backgroundColor(Color.Blue)
          .fontColor(Color.White)

        Button('发送16进制')
          .onClick(() => this.sendHexData())
          .layoutWeight(1)
          .backgroundColor(Color.Orange)
          .fontColor(Color.White)

        Button('发送(回车)')
          .onClick(() => this.sendDataWithCRLF())
          .layoutWeight(1)
          .backgroundColor(Color.Green)
          .fontColor(Color.White)
      }.width('90%')

      // 快速测试按钮
      Text('快速测试').fontSize(16).fontWeight(FontWeight.Medium).width('90%')
        .textAlign(TextAlign.Start)

      Row({ space: 10 }) {
        Button('AT')
          .onClick(() => this.sendTestCommand('AT'))
          .layoutWeight(1)
          .backgroundColor(Color.Pink)
          .fontColor(Color.White)

        Button('HELLO')
          .onClick(() => this.sendTestCommand('HELLO'))
          .layoutWeight(1)
          .backgroundColor(Color.Pink)
          .fontColor(Color.White)

        Button('TEST')
          .onClick(() => this.sendTestCommand('TEST'))
          .layoutWeight(1)
          .backgroundColor(Color.Pink)
          .fontColor(Color.White)
      }.width('90%')

      // 接收数据区域
      Text('接收数据').fontSize(18).fontWeight(FontWeight.Medium).width('90%')
        .textAlign(TextAlign.Start)

      Row({ space: 10 }) {
        Text('超时(ms):').fontSize(14)
        TextInput({ text: this.timeoutMs.toString() })
          .width('25%')
          .onChange((value: string) => {
            const timeout = parseInt(value);
            if (!isNaN(timeout)) {
              this.timeoutMs = timeout;
            }
          })

        Button('读取数据')
          .onClick(() => this.readUartData())
          .layoutWeight(1)
          // .backgroundColor(Color.Purple)
          .fontColor(Color.White)

        Button('自动读取')
          .onClick(() => this.startAutoRead())
          .layoutWeight(1)
          .backgroundColor(Color.Pink)
          .fontColor(Color.White)
      }.width('90%')

      Scroll() {
        Text(this.receivedData || '暂无接收数据\n接收的数据将显示在这里')
          .fontSize(14)
          .textAlign(TextAlign.Start)
          .padding(10)
          .backgroundColor(Color.White)
          .border({ width: 1, color: Color.Grey })
          .width('90%')
          // .minHeight(120)
      }
      .width('100%')
      .height(150)

      Row({ space: 10 }) {
        Button('清空接收区')
          .onClick(() => this.clearReceivedData())
          .layoutWeight(1)
          .backgroundColor(Color.Grey)
          .fontColor(Color.White)

        Button('发送01 02 03')
          .onClick(() => {
            this.sendData = '010203';
            this.sendHexData();
          })
          .layoutWeight(1)
          .backgroundColor(Color.Brown)
          .fontColor(Color.White)
      }.width('90%')

      // 日志区域
      Text('操作日志').fontSize(18).fontWeight(FontWeight.Medium).width('90%')
        .textAlign(TextAlign.Start)

      Row({ space: 10 }) {
        Text(`日志数量: ${this.logMessages.length}`).fontSize(12)
        Button('清空日志')
          .onClick(() => this.clearLog())
          .fontSize(12)
          .backgroundColor(Color.Grey)
          .fontColor(Color.White)
      }.width('90%')

      Scroll() {
        Column({ space: 2 }) {
          ForEach(this.logMessages, (log: string, index: number) => {
            Text(log)
              .fontSize(12)
              .textAlign(TextAlign.Start)
              .width('100%')
              .padding(5)
              .backgroundColor(index % 2 === 0 ? Color.White : '#F5F5F5')
          }, (log: string) => log)
        }
        .width('100%')
      }
      .width('90%')
      .height(200)
      .border({ width: 1, color: Color.Grey })
      .margin({ bottom: 20 })

    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F0F0F0')
    .alignItems(HorizontalAlign.Center)
  }
}
