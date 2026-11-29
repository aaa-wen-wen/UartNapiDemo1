import { uartService, UartState } from './UartService';

/**
 * 传感器数据（温湿度/光照），由 UART 串口 JSON 解析得到。
 * 数据格式与原 MQTT 一致：{"temp":..,"humi":..,"light":..}
 */
export interface SensorData {
  temp: number;
  humi: number;
  light: number;
  timestamp: number;
}

export enum ConnState { DISCONNECTED, CONNECTING, CONNECTED, ERROR }

export interface DataListener {
  onSensorData(data: SensorData): void;
  onConnectionStateChange(state: ConnState, msg: string): void;
}

/**
 * 温湿度/光照服务（UART 版）
 *
 * 原实现基于 @ohos/mqtt 订阅 gateway/sensor；现改为通过 UartService 从串口
 * 接收 JSON 数据。收到一条串口数据时：
 *   - 能解析成包含 temp/humi/light 的 JSON → 作为传感器数据分发给监听器
 *   - 其他内容 → 忽略（交给 NetworkService 处理文字消息）
 *
 * 对外接口（SensorData / DataListener / ConnState / mqttService）保持不变，
 * 页面无需改动。
 */
export class MqttService {
  private static instance: MqttService;
  private listeners: DataListener[] = [];
  private _state: ConnState = ConnState.DISCONNECTED;
  // 串口数据可能分段到达，用 buffer 累积，遇到换行按行解析
  private buffer: string = '';
  private dataHandler: (data: string) => void = (data: string) => this.onUartData(data);
  private stateHandler: (state: UartState, message: string) => void =
    (state: UartState) => this.onUartState(state);

  static getInstance(): MqttService {
    if (!MqttService.instance) MqttService.instance = new MqttService();
    return MqttService.instance;
  }

  get state(): ConnState { return this._state; }

  addListener(l: DataListener): void {
    if (this.listeners.indexOf(l) === -1) this.listeners.push(l);
  }

  removeListener(l: DataListener): void {
    const i = this.listeners.indexOf(l);
    if (i !== -1) this.listeners.splice(i, 1);
  }

  async connect(): Promise<void> {
    if (this._state === ConnState.CONNECTED || this._state === ConnState.CONNECTING) return;
    this.setState(ConnState.CONNECTING, 'connecting...');

    this.buffer = '';
    uartService.onDataReceived(this.dataHandler);
    uartService.onStateChange(this.stateHandler);

    try {
      const ok = uartService.openUart('/dev/ttyS3', 115200);
      if (ok) {
        this.setState(ConnState.CONNECTED, 'connected');
      } else {
        this.setState(ConnState.ERROR, 'open uart failed');
      }
    } catch (e) {
      const msg = e instanceof Error ? e.message : JSON.stringify(e);
      this.setState(ConnState.ERROR, msg);
    }
  }

  async sendControl(device: string, action: number): Promise<boolean> {
    if (this._state !== ConnState.CONNECTED) return false;
    try {
      const payload = JSON.stringify({ device: device, action: action });
      return uartService.sendText(payload);
    } catch (_e) { return false; }
  }

  async disconnect(): Promise<void> {
    uartService.offDataReceived(this.dataHandler);
    uartService.offStateChange(this.stateHandler);
    try {
      uartService.closeUart();
    } catch (_e) {}
    this.buffer = '';
    this.setState(ConnState.DISCONNECTED, 'disconnected');
  }

  private onUartState(state: UartState): void {
    if (state === UartState.OPENED) {
      this.setState(ConnState.CONNECTED, 'connected');
    } else {
      this.setState(ConnState.DISCONNECTED, 'disconnected');
    }
  }

  private onUartData(data: string): void {
    this.buffer += data;
    // 没有换行时尝试整段解析；失败则等待更多数据
    let idx: number;
    while ((idx = this.buffer.indexOf('\n')) !== -1) {
      const line = this.buffer.substring(0, idx).trim();
      this.buffer = this.buffer.substring(idx + 1);
      if (line.length > 0) {
        this.tryParseSensor(line);
      }
    }
    // 缓冲里剩余内容（无换行）也尝试解析
    if (this.buffer.trim().length > 0) {
      this.tryParseSensor(this.buffer.trim());
    }
  }

  private tryParseSensor(text: string): void {
    try {
      const obj = JSON.parse(text) as Record<string, number>;
      if (obj && typeof obj.temp === 'number' && typeof obj.humi === 'number' &&
          typeof obj.light === 'number') {
        const data: SensorData = {
          temp: obj.temp,
          humi: obj.humi,
          light: obj.light,
          timestamp: Date.now()
        };
        for (const l of this.listeners) {
          try { l.onSensorData(data); } catch (_e) {}
        }
      }
    } catch (_e) {
      // 非传感器 JSON，忽略（由 NetworkService 处理）
    }
  }

  private setState(s: ConnState, msg: string): void {
    this._state = s;
    for (const l of this.listeners) {
      try { l.onConnectionStateChange(s, msg); } catch (_e) {}
    }
  }
}

export const mqttService = MqttService.getInstance();
