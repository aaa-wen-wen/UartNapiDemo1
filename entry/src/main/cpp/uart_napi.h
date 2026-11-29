#ifndef UART_NAPI_H
#define UART_NAPI_H

#include <napi/native_api.h>
#include <fcntl.h>
#include <unistd.h>
#include <termios.h>
#include <cstring>
#include <thread>
#include <atomic>
#include <vector>
#include <hilog/log.h>

namespace UartNapi {
    class UartController {
    public:
        UartController();
        ~UartController();
        
        bool OpenUart(const std::string& device, int baudRate);
        void CloseUart();
        bool WriteData(const std::vector<uint8_t>& data);
        std::vector<uint8_t> ReadData(int timeoutMs = 100);
        bool IsOpen() const { return uartFd_ != -1; }
        
    private:
        int uartFd_;
        std::atomic<bool> isRunning_;
        std::string devicePath_;
        
        bool ConfigureUart(int baudRate);
        speed_t GetBaudRate(int baud);
    };

    // NAPI函数声明
    napi_value OpenUart(napi_env env, napi_callback_info info);
    napi_value CloseUart(napi_env env, napi_callback_info info);
    napi_value WriteData(napi_env env, napi_callback_info info);
    napi_value ReadData(napi_env env, napi_callback_info info);
    napi_value Init(napi_env env, napi_value exports);
}

#endif // UART_NAPI_H