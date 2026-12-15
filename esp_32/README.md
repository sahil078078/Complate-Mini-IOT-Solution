# ESP32 firmware · NEXHOME

[Arduino sketch](iot_esp32_code/iot_esp32_code.ino) ESP32-WROOM-32 DevKit V1 ke liye hai. Board station mode mein aapke Wi-Fi se judta hai. Wi-Fi credentials, server address aur board token sketch mein configure hote hain.

## Configure aur upload

1. [Backend start karein](../README.md) aur Flutter mein **Devices → Register** se board ki unique ID/token lein. Postman se bhi registration kar sakte hain.
2. Arduino IDE mein Boards Manager se **esp32 by Espressif Systems**, version **2.0.17** install karein. Library Manager se **ArduinoJson** install karein (sketch v6-style API use karta hai). WiFi aur HTTPClient ESP32 core ke saath aate hain.
3. Sketch kholein. Upar existing constants ki values apne setup ke hisab se badlein. Har board ka apna token use karein.

```cpp
const char* WIFI_SSID     = "YOUR_WIFI_SSID";
const char* WIFI_PASSWORD = "YOUR_WIFI_PASSWORD";
const char* BACKEND_URL   = "http://192.168.1.42:3000";
const char* DEVICE_ID     = "YOUR_REGISTERED_DEVICE_ID";
const char* DEVICE_TOKEN  = "YOUR_DEVICE_TOKEN";
```

4. Apna 2.4 GHz Wi-Fi aur PC ke active adapter ka IPv4 use karein. USB se board connect karein, **Tools → Board** mein matching ESP32 DevKit board aur **Tools → Port** mein uska COM port select karein. **Verify**, phir **Upload** karein.
5. Serial Monitor **115200 baud** par kholein. Reset ke baad backend address, device ID, `Wi-Fi connected` aur board ka IP dekhein. `Heartbeat sent` backend access confirm karta hai. Board par print hua IP board ka apna address hai.

## GPIO mapping

| Sketch constant | GPIO | Connection |
| --- | --- | --- |
| `NTC_PIN` | 34 | 10 kΩ B3950 NTC divider ka analog signal |
| `TRIG_PIN` | 25 | HC-SR04 TRIG |
| `ECHO_PIN` | 26 | HC-SR04 ECHO, 5 V echo ke liye 3.3 V level divider |
| `RELAY_LED` | 32 | Active-low relay CH1, LED |
| `RELAY_FAN` | 33 | Active-low relay CH2, fan |

Boot par dono relays OFF hote hain. Wiring ke liye [project diagram](../UserDoc/NEXHOME_Relay_Wiring_Diagram.png) aur [hardware guide](../UserDoc/NEXHOME_Smart_Home_Backend_ESP32_Wiring_Guide.pdf) dekhein.

## Loop aur backend behavior

| Kaam | Sketch interval | Kya expect karein |
| --- | --- | --- |
| Heartbeat | 5 s | Device online status update hota hai. Default backend 15 s se purane last-seen ko agle monitor check par offline karta hai. |
| Sensor sampling | 10 s | Temperature aur distance locally read hote hain. |
| Pending command poll | 10 s | Board LED/fan set karta hai, phir command ID par ACK bhejta hai. Default command expiry 30 s hai. |
| Telemetry | 60 s | Kam se kam ek valid sensor ho to valid readings aur dono output states upload hote hain. |
| Disconnected Wi-Fi retry | 10 s | Configured network se reconnect ki koshish hoti hai. |

Command handling ke liye `processCommand()` aur `acknowledgeCommand()` dekhein. ACK command record update karta hai. Current sketch output state agli valid telemetry mein publish karta hai, isliye app ki confirmation der se aa sakti hai. Naya firmware output turant sync karna chahe to relay apply karne ke baad documented `/state` endpoint use kar sakta hai. [Backend API aur payloads](../esp32-iot-backend/README.md)
