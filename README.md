# NEXHOME · ESP32 Smart Home

NEXHOME se phone par ESP32 ka temperature (°C), distance (cm) aur LED/fan ki state dekh sakte hain. Flutter app PC par chal rahe Express backend ko command bhejti hai. ESP32 Wi-Fi par backend se command leta hai, relay switch karta hai aur readings wapas bhejta hai.

## 1. Windows par backend chalu karein

Node.js 18+ aur npm install hone chahiye. Project ke root folder mein PowerShell kholein.

```powershell
cd .\esp32-iot-backend
node --version
npm.cmd ci
notepad .env
```

`.env` isi folder mein save karein. Agar file pehle se hai, uski existing settings check karein. Public-safe [backend config example](esp32-iot-backend/.env.example) mein saari default settings di gayi hain. Naye setup ke liye neeche ki teen lines daalein aur `YOUR_PRIVATE_ADMIN_KEY` ki jagah apni lambi, private key likhein. `.env` ko kabhi Git mein commit na karein.

```dotenv
HOST=0.0.0.0
PORT=3000
ADMIN_API_KEY=YOUR_PRIVATE_ADMIN_KEY
```

```powershell
npm.cmd start
```

Is terminal ko khula rakhein. PC ke browser mein `http://localhost:3000/api/health` kholein. JSON mein `"status":"healthy"` milna chahiye. Server rokne ke liye **Ctrl+C** dabayein. Agar `.env` badlein to server dobara start karein.

## 2. PC ka IPv4 mobile par use karein

1. PC aur phone ko ek hi LAN par rakhein. PC Ethernet par bhi ho sakta hai agar phone ka Wi-Fi usi router se juda hai.
2. PC par doosre PowerShell mein `ipconfig` chalayein. Active **Wireless LAN adapter Wi-Fi** ya **Ethernet adapter** ke neeche **IPv4 Address** dekhein. _Default Gateway_ router ka address hai. Neeche `192.168.1.42` sirf example hai.
3. **Phone ke browser** mein `http://192.168.1.42:3000/api/health` kholein, apna PC IPv4 lagakar. Yahan bhi `healthy` milne par phone se backend tak connection confirm hai.
4. NEXHOME mein **Settings** kholein. Backend URL mein `http://192.168.1.42:3000` aur **Admin API Key (X-Admin-Key)** mein backend ki `ADMIN_API_KEY` daalein. **Save** dabayein. **Test Connection** se health dobara check kar sakte hain. Phir **Devices** kholein. Naye backend par empty list bhi valid result hai. `401` aaye to key milayein.

| Jagah                                       | Example address                       |
| ------------------------------------------- | ------------------------------------- |
| PC browser mein health check                | `http://localhost:3000/api/health`    |
| Phone browser mein health check             | `http://192.168.1.42:3000/api/health` |
| Flutter Settings aur ESP32 ka `BACKEND_URL` | `http://192.168.1.42:3000`            |

App aur sketch khud `/api/...` jodte hain. Dono ko sirf scheme, PC ka IPv4 aur port dein. Phone par `localhost` phone ko point karta hai. Agar port badla hai to sabhi URLs mein wahi port use karein.

## 3. App chalayein aur board register karein

Android phone ke liye workspace mein [app-release.apk](UserDoc/app-release.apk) diya hai. Source se chalane aur APK build karne ki commands [Flutter README](Flutter_App_IOT_ESP32/README.md) mein hain.

1. App mein **Devices → Register** kholein. Device Name daalein, chahein to Location bhi daalein.
2. Registration ke baad mila `deviceId` aur `token` usi board ke liye save karein. Existing registration ke liye **Admin** tab mein registry dekhein. Har board ko apni alag ID/token pair dein.
3. [ESP32 setup guide](esp_32/README.md) ke mutabik sketch mein Wi-Fi, backend URL aur device credentials bharein. USB se upload karein aur Serial Monitor **115200 baud** par kholein.
4. **Home** par apna device select karein. Pehle heartbeat se online status aata hai. Valid sensor reading milne par telemetry lagbhag har 60 seconds mein aati hai. LED ya fan switch karne par board agle command poll mein relay badalta hai.

## API aur source code

| Component | Kahan se shuru karein                                                                                       |
| --------- | ----------------------------------------------------------------------------------------------------------- |
| Backend   | [API reference, authentication aur PowerShell examples](esp32-iot-backend/README.md)                        |
| Flutter   | [Mobile setup, screens aur code structure](Flutter_App_IOT_ESP32/README.md)                                 |
| ESP32     | [Board, pins, sketch configuration aur timing](esp_32/README.md)                                            |
| Postman   | [Import karne ke liye API collection](esp32-iot-backend/examples/ESP32-IoT-Backend.postman_collection.json) |

## Agar connection ya readings na aayein

| Kya dikh raha hai                                          | Kya check karein                                                                                                                                                                                                                  |
| ---------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| PC par bhi health URL fail                                 | Server terminal mein startup error aur port dekhein. `.env` file ka naam check karein, khaaskar Windows par `.env.txt`.                                                                                                           |
| PC healthy, phone par timeout                              | Active adapter ka IPv4 aur port dobara dekhein. Phone ko LAN wale Wi-Fi par rakhein. Guest Wi-Fi/client isolation local devices ko alag kar sakta hai. Trusted Private network par Windows Firewall mein Node.js ko allow karein. |
| Phone browser healthy, app mein error                      | Settings mein base URL se `/api/health` ya `/api` hatayein. Protected requests par `401` ke liye Admin API Key check karein.                                                                                                      |
| App connected, board offline                               | Serial Monitor mein Wi-Fi, backend URL aur heartbeat dekhein. Device request par `404` ho to registration/ID aur `401` ho to usi ID ka token check karein.                                                                        |
| Board online, lekin reading ya switch purana dikh raha hai | Heartbeat har 5 s aur telemetry har 60 s hai. Serial Monitor mein `Telemetry uploaded` ya `Telemetry skipped: invalid sensors` dekhein. ACK aur reported output alag updates hain.                                                |
| Router restart ke baad connection band                     | `ipconfig` dobara chalayein. PC ka IP badla ho to app Settings aur sketch update karke board re-upload karein. Router mein PC ke liye DHCP reservation address stable rakhta hai.                                                 |
