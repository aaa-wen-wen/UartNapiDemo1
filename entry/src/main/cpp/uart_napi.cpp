#include "uart_napi.h"

namespace UartNapi {
    UartController::UartController() : uartFd_(-1), isRunning_(false) {
        OH_LOG_INFO(LOG_APP, "UartController constructor");
    }

    UartController::~UartController() {
        CloseUart();
        OH_LOG_INFO(LOG_APP, "UartController destructor");
    }

    speed_t UartController::GetBaudRate(int baud) {
        switch (baud) {
            case 9600: return B9600;
            case 19200: return B19200;
            case 38400: return B38400;
            case 57600: return B57600;
            case 115200: return B115200;
            case 230400: return B230400;
            case 460800: return B460800;
            case 500000: return B500000;
            case 576000: return B576000;
            case 921600: return B921600;
            case 1000000: return B1000000;
            case 1152000: return B1152000;
            case 1500000: return B1500000;
            case 2000000: return B2000000;
            case 2500000: return B2500000;
            case 3000000: return B3000000;
            case 3500000: return B3500000;
            case 4000000: return B4000000;
            default: return B115200;
        }
    }

    bool UartController::ConfigureUart(int baudRate) {
        struct termios options;
        
        // 获取当前串口配置
        if (tcgetattr(uartFd_, &options) != 0) {
            OH_LOG_ERROR(LOG_APP, "Failed to get uart attributes");
            return false;
        }

        // 设置输入输出波特率
        speed_t speed = GetBaudRate(baudRate);
        cfsetispeed(&options, speed);
        cfsetospeed(&options, speed);

        // 8位数据位，无奇偶校验，1位停止位
        options.c_cflag &= ~PARENB;
        options.c_cflag &= ~CSTOPB;
        options.c_cflag &= ~CSIZE;
        options.c_cflag |= CS8;

        // 启用接收器，忽略调制解调器控制线
        options.c_cflag |= (CLOCAL | CREAD);

        // 关闭流控制
        options.c_cflag &= ~CRTSCTS;

        // 原始输入模式
        options.c_lflag &= ~(ICANON | ECHO | ECHOE | ISIG);

        // 关闭软件流控制
        options.c_iflag &= ~(IXON | IXOFF | IXANY);

        // 原始输出模式
        options.c_oflag &= ~OPOST;

        // 设置超时和最小读取字符数
        options.c_cc[VMIN] = 0;  // 最小读取字符数
        options.c_cc[VTIME] = 1; // 超时时间 (0.1秒)

        // 立即应用配置
        if (tcsetattr(uartFd_, TCSANOW, &options) != 0) {
            OH_LOG_ERROR(LOG_APP, "Failed to set uart attributes");
            return false;
        }

        // 清空输入输出缓冲区
        tcflush(uartFd_, TCIOFLUSH);

        OH_LOG_INFO(LOG_APP, "Uart configured successfully with baud rate: %d", baudRate);
        return true;
    }

    bool UartController::OpenUart(const std::string& device, int baudRate) {
        OH_LOG_INFO(LOG_APP, "Opening uart: %s with baud rate: %d", device.c_str(), baudRate);

        if (IsOpen()) {
            OH_LOG_WARN(LOG_APP, "Uart already opened, closing first");
            CloseUart();
        }

        // 以读写和非阻塞方式打开串口设备
        uartFd_ = open(device.c_str(), O_RDWR | O_NOCTTY | O_NONBLOCK);
        if (uartFd_ == -1) {
            OH_LOG_ERROR(LOG_APP, "Failed to open uart device: %s, error: %s", 
                        device.c_str(), strerror(errno));
            return false;
        }

        // 配置串口参数
        if (!ConfigureUart(baudRate)) {
            close(uartFd_);
            uartFd_ = -1;
            return false;
        }

        devicePath_ = device;
        isRunning_ = true;
        
        OH_LOG_INFO(LOG_APP, "Uart opened successfully with file descriptor: %d", uartFd_);
        return true;
    }

    void UartController::CloseUart() {
        if (IsOpen()) {
            OH_LOG_INFO(LOG_APP, "Closing uart: %s", devicePath_.c_str());
            isRunning_ = false;
            close(uartFd_);
            uartFd_ = -1;
            OH_LOG_INFO(LOG_APP, "Uart closed successfully");
        }
    }

    bool UartController::WriteData(const std::vector<uint8_t>& data) {
        if (!IsOpen()) {
            OH_LOG_ERROR(LOG_APP, "Uart not opened, cannot write data");
            return false;
        }

        if (data.empty()) {
            OH_LOG_WARN(LOG_APP, "Write data is empty");
            return true;
        }

        ssize_t bytesWritten = write(uartFd_, data.data(), data.size());
        if (bytesWritten == -1) {
            OH_LOG_ERROR(LOG_APP, "Failed to write data to uart, error: %s", strerror(errno));
            return false;
        }

        OH_LOG_DEBUG(LOG_APP, "Written %zd bytes to uart", bytesWritten);
        return true;
    }

    std::vector<uint8_t> UartController::ReadData(int timeoutMs) {
        std::vector<uint8_t> buffer;
        
        if (!IsOpen()) {
            OH_LOG_ERROR(LOG_APP, "Uart not opened, cannot read data");
            return buffer;
        }

        const int BUFFER_SIZE = 1024;
        uint8_t tempBuffer[BUFFER_SIZE];
        
        // 轮询读取数据
        auto startTime = std::chrono::steady_clock::now();
        
        while (isRunning_) {
            // 检查是否超时
            auto currentTime = std::chrono::steady_clock::now();
            auto elapsed = std::chrono::duration_cast<std::chrono::milliseconds>(currentTime - startTime);
            if (elapsed.count() >= timeoutMs) {
                OH_LOG_DEBUG(LOG_APP, "Read timeout after %d ms", timeoutMs);
                break;
            }

            // 尝试读取数据
            ssize_t bytesRead = read(uartFd_, tempBuffer, BUFFER_SIZE);
            if (bytesRead > 0) {
                OH_LOG_DEBUG(LOG_APP, "Read %zd bytes from uart", bytesRead);
                buffer.insert(buffer.end(), tempBuffer, tempBuffer + bytesRead);
                
                // 如果读取的数据小于缓冲区大小，说明没有更多数据了
                if (bytesRead < BUFFER_SIZE) {
                    break;
                }
            } else if (bytesRead == -1) {
                if (errno != EAGAIN && errno != EWOULDBLOCK) {
                    OH_LOG_ERROR(LOG_APP, "Error reading from uart: %s", strerror(errno));
                    break;
                }
                // 没有数据可读，短暂休眠后继续轮询
                std::this_thread::sleep_for(std::chrono::milliseconds(10));
            } else {
                // bytesRead == 0，连接关闭
                OH_LOG_WARN(LOG_APP, "Uart connection closed");
                break;
            }
        }

        OH_LOG_INFO(LOG_APP, "Total read %zu bytes from uart", buffer.size());
        return buffer;
    }

    // 全局UART控制器实例
    static UartController g_uartController;

    // NAPI函数实现
    napi_value OpenUart(napi_env env, napi_callback_info info) {
        OH_LOG_INFO(LOG_APP, "OpenUart function called");

        size_t argc = 2;
        napi_value args[2];
        napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);

        if (argc < 2) {
            napi_throw_error(env, nullptr, "Wrong number of arguments");
            return nullptr;
        }

        // 获取设备路径
        char device[256];
        size_t deviceLen;
        napi_get_value_string_utf8(env, args[0], device, sizeof(device), &deviceLen);

        // 获取波特率
        int baudRate;
        napi_get_value_int32(env, args[1], &baudRate);

        OH_LOG_INFO(LOG_APP, "Opening uart with device: %s, baudRate: %d", device, baudRate);

        bool result = g_uartController.OpenUart(device, baudRate);
        
        napi_value napiResult;
        napi_get_boolean(env, result, &napiResult);
        
        OH_LOG_INFO(LOG_APP, "OpenUart result: %s", result ? "true" : "false");
        return napiResult;
    }

    napi_value CloseUart(napi_env env, napi_callback_info info) {
        OH_LOG_INFO(LOG_APP, "CloseUart function called");
        g_uartController.CloseUart();
        
        napi_value result;
        napi_get_undefined(env, &result);
        return result;
    }

    napi_value WriteData(napi_env env, napi_callback_info info) {
        OH_LOG_INFO(LOG_APP, "WriteData function called");

        size_t argc = 1;
        napi_value args[1];
        napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);

        if (argc < 1) {
            napi_throw_error(env, nullptr, "Wrong number of arguments");
            return nullptr;
        }

        // 获取Uint8Array数据
        napi_typedarray_type type;
        size_t length;
        void* data;
        napi_value arraybuffer;
        size_t byteOffset;
        
        napi_get_typedarray_info(env, args[0], &type, &length, &data, &arraybuffer, &byteOffset);
        
        if (type != napi_uint8_array) {
            napi_throw_error(env, nullptr, "Expected Uint8Array");
            return nullptr;
        }

        OH_LOG_DEBUG(LOG_APP, "Writing %zu bytes to uart", length);

        std::vector<uint8_t> writeData(static_cast<uint8_t*>(data), static_cast<uint8_t*>(data) + length);
        bool result = g_uartController.WriteData(writeData);
        
        napi_value napiResult;
        napi_get_boolean(env, result, &napiResult);
        
        OH_LOG_INFO(LOG_APP, "WriteData result: %s", result ? "true" : "false");
        return napiResult;
    }

    napi_value ReadData(napi_env env, napi_callback_info info) {
        OH_LOG_INFO(LOG_APP, "ReadData function called");

        size_t argc = 1;
        napi_value args[1];
        napi_get_cb_info(env, info, &argc, args, nullptr, nullptr);

        int timeoutMs = 100; // 默认超时时间
        if (argc >= 1) {
            napi_get_value_int32(env, args[0], &timeoutMs);
        }

        OH_LOG_DEBUG(LOG_APP, "Reading data with timeout: %d ms", timeoutMs);

        std::vector<uint8_t> readData = g_uartController.ReadData(timeoutMs);
        
        // 创建Uint8Array返回数据
        napi_value arraybuffer;
        void* arraybufferData;
        napi_create_arraybuffer(env, readData.size(), &arraybufferData, &arraybuffer);
        
        if (!readData.empty()) {
            memcpy(arraybufferData, readData.data(), readData.size());
        }
        
        napi_value result;
        napi_create_typedarray(env, napi_uint8_array, readData.size(), arraybuffer, 0, &result);
        
        OH_LOG_INFO(LOG_APP, "ReadData returning %zu bytes", readData.size());
        return result;
    }

    napi_value Init(napi_env env, napi_value exports) {
        OH_LOG_INFO(LOG_APP, "Initializing UART NAPI module");

        napi_property_descriptor desc[] = {
            { "openUart", nullptr, OpenUart, nullptr, nullptr, nullptr, napi_default, nullptr },
            { "closeUart", nullptr, CloseUart, nullptr, nullptr, nullptr, napi_default, nullptr },
            { "writeData", nullptr, WriteData, nullptr, nullptr, nullptr, napi_default, nullptr },
            { "readData", nullptr, ReadData, nullptr, nullptr, nullptr, napi_default, nullptr }
        };
        
        napi_define_properties(env, exports, sizeof(desc) / sizeof(desc[0]), desc);
        
        OH_LOG_INFO(LOG_APP, "UART NAPI module initialized successfully");
        return exports;
    }
}

// 模块注册代码 - 直接从原来的index.cpp移过来
EXTERN_C_START
static napi_module uart_module = {
    .nm_version = 1,
    .nm_flags = 0,
    .nm_filename = nullptr,
    .nm_register_func = UartNapi::Init,
    .nm_modname = "entry",
    .nm_priv = ((void*)0),
    .reserved = {0},
};

extern "C" __attribute__((constructor)) void RegisterUartModule() {
    napi_module_register(&uart_module);
}
EXTERN_C_END