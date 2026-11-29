// 温湿度数据接口
export interface SensorData {
  temperature: number;  // 温度（摄氏度）
  humidity: number;     // 湿度（百分比）
  timestamp: number;    // 时间戳
}

// 传感器状态监听器
export interface SensorDataListener {
  onDataReceived(data: SensorData): void;
  onError(error: string): void;
}

// GPIO配置 - SC-3568HA开发板适配
export interface GpioConfig {
  dataPin: number;      // 数据引脚 (RK3568: GPIO0_A3 = 3, GPIO0_B0 = 8)
  clockPin?: number;    // 时钟引脚
  powerPin?: number;    // 电源引脚
}

// 温湿度传感器服务类
export class TemperatureHumidityService {
  private static instance: TemperatureHumidityService;
  private listeners: SensorDataListener[] = [];
  private isReading: boolean = false;
  private readInterval: number = 2000; // 读取间隔（毫秒）
  private intervalId: number = -1;
  private gpioConfig: GpioConfig;
  
  // 模拟数据（实际硬件连接时需要替换为真实的GPIO读取）
  private mockTemperature: number = 25.0;
  private mockHumidity: number = 60.0;
  
  private constructor(config: GpioConfig) {
    this.gpioConfig = config;
  }
  
  // 获取单例实例 - SC-3568HA开发板默认配置
  public static getInstance(config?: GpioConfig): TemperatureHumidityService {
    if (!TemperatureHumidityService.instance) {
      if (!config) {
        // SC-3568HA开发板默认GPIO配置
        // GPIO0_A3 = 3 (用于数据引脚)
        // GPIO0_B0 = 8 (用于时钟引脚)
        // GPIO1_A0 = 32 (用于电源控制)
        config = {
          dataPin: 3,    // GPIO0_A3
          clockPin: 8,   // GPIO0_B0
          powerPin: 32   // GPIO1_A0
        } as GpioConfig;
      }
      TemperatureHumidityService.instance = new TemperatureHumidityService(config);
    }
    return TemperatureHumidityService.instance;
  }
  
  // 初始化传感器
  public async initialize(): Promise<boolean> {
    try {
      // TODO: 实际硬件初始化代码
      // 这里需要根据具体的传感器型号（如DHT11、DHT22等）进行初始化
      // 示例伪代码：
      // await this.initializeGpio();
      // await this.powerOnSensor();
      
      console.log('温湿度传感器初始化成功');
      return true;
    } catch (error) {
      console.error('温湿度传感器初始化失败:', error);
      return false;
    }
  }
  
  // 开始读取数据
  public startReading(): void {
    if (this.isReading) {
      console.warn('传感器已经在读取中');
      return;
    }
    
    this.isReading = true;
    this.intervalId = setInterval(() => {
      this.readSensorData();
    }, this.readInterval);
    
    console.log('开始读取温湿度数据');
  }
  
  // 停止读取数据
  public stopReading(): void {
    if (!this.isReading) {
      return;
    }
    
    this.isReading = false;
    if (this.intervalId !== -1) {
      clearInterval(this.intervalId);
      this.intervalId = -1;
    }
    
    console.log('停止读取温湿度数据');
  }
  
  // 添加数据监听器
  public addListener(listener: SensorDataListener): void {
    this.listeners.push(listener);
  }
  
  // 移除数据监听器
  public removeListener(listener: SensorDataListener): void {
    const index = this.listeners.indexOf(listener);
    if (index !== -1) {
      this.listeners.splice(index, 1);
    }
  }
  
  // 读取传感器数据
  private async readSensorData(): Promise<void> {
    try {
      const data = await this.readFromGpio();
      this.notifyListeners(data);
    } catch (error) {
      this.notifyError(`读取传感器数据失败: ${error}`);
    }
  }
  
  // 从GPIO读取数据（模拟实现）
  private async readFromGpio(): Promise<SensorData> {
    // TODO: 实际硬件读取代码
    // 这里需要根据具体的传感器型号实现GPIO读取逻辑
    // 示例伪代码：
    // const rawData = await this.readGpioPins();
    // const temperature = this.parseTemperature(rawData);
    // const humidity = this.parseHumidity(rawData);
    
    // 模拟数据变化
    this.mockTemperature += (Math.random() - 0.5) * 2; // 温度变化范围 -1 到 +1
    this.mockHumidity += (Math.random() - 0.5) * 5;   // 湿度变化范围 -2.5 到 +2.5
    
    // 限制范围
    this.mockTemperature = Math.max(-10, Math.min(45, this.mockTemperature));
    this.mockHumidity = Math.max(10, Math.min(95, this.mockHumidity));
    
    const result: SensorData = {
      temperature: parseFloat(this.mockTemperature.toFixed(1)),
      humidity: Math.round(this.mockHumidity),
      timestamp: Date.now()
    };
    return result;
  }
  
  // 通知所有监听器
  private notifyListeners(data: SensorData): void {
    this.listeners.forEach(listener => {
      try {
        listener.onDataReceived(data);
      } catch (error) {
        console.error('监听器处理数据时出错:', error);
      }
    });
  }
  
  // 通知所有监听器错误
  private notifyError(error: string): void {
    this.listeners.forEach(listener => {
      try {
        listener.onError(error);
      } catch (err) {
        console.error('监听器处理错误时出错:', err);
      }
    });
  }
  
  // 设置读取间隔
  public setReadInterval(interval: number): void {
    if (interval < 500) {
      console.warn('读取间隔不能小于500ms');
      return;
    }
    
    this.readInterval = interval;
    
    // 如果正在读取，重启定时器
    if (this.isReading) {
      this.stopReading();
      this.startReading();
    }
  }
  
  // 获取当前读取间隔
  public getReadInterval(): number {
    return this.readInterval;
  }
  
  // 是否正在读取
  public isActive(): boolean {
    return this.isReading;
  }
  
  // GPIO初始化（占位方法）
  private async initializeGpio(): Promise<void> {
    // TODO: 实现GPIO初始化
    // 需要根据OpenHarmony的GPIO API进行实现
  }
  
  // 传感器上电（占位方法）
  private async powerOnSensor(): Promise<void> {
    // TODO: 实现传感器上电控制
    if (this.gpioConfig.powerPin !== undefined) {
      // 控制电源引脚
    }
  }
  
  // 解析温度数据（占位方法）
  private parseTemperature(rawData: number[]): number {
    // TODO: 根据传感器协议解析温度数据
    return 25.0;
  }
  
  // 解析湿度数据（占位方法）
  private parseHumidity(rawData: number[]): number {
    // TODO: 根据传感器协议解析湿度数据
    return 60.0;
  }
}

// 传感器数据处理器
export class SensorDataProcessor {
  // 根据温湿度数据判断小猫状态
  public static determineCatState(temperature: number, humidity: number): string {
    // 温度判断
    if (temperature < 15) {
      return 'cold'; // 寒冷
    } else if (temperature > 30) {
      return 'hot';  // 炎热
    }
    
    // 湿度判断
    if (humidity > 80) {
      return 'humid'; // 潮湿
    } else if (humidity < 30) {
      return 'dry';   // 干燥
    }
    
    return 'normal'; // 正常
  }
  
  // 获取状态描述
  public static getStateDescription(state: string): string {
    switch (state) {
      case 'cold':
        return '寒冷';
      case 'hot':
        return '炎热';
      case 'humid':
        return '潮湿';
      case 'dry':
        return '干燥';
      default:
        return '舒适';
    }
  }
  
  // 获取建议消息
  public static getSuggestionMessage(state: string): string {
    switch (state) {
      case 'cold':
        return '建议开启暖气或穿上保暖衣物';
      case 'hot':
        return '建议开启空调或风扇降温';
      case 'humid':
        return '建议开启除湿机';
      case 'dry':
        return '建议使用加湿器';
      default:
        return '环境舒适，保持现状';
    }
  }
}