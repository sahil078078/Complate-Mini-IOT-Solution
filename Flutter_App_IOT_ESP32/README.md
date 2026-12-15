# NEXHOME Flutter app

Android phone se registered ESP32 devices monitor karne aur LED/fan commands bhejne ke liye pehle [backend start karein aur phone par health URL check karein](../README.md).

## Source se Android par chalayein

Flutter SDK aur Android toolchain chahiye. Project ka documented Flutter version **3.41.4** hai, `pubspec.yaml` mein Dart **^3.8.0** hai aur Android build Java **17** target karta hai. Phone mein USB debugging enable karein, USB cable lagayein aur phone par debugging prompt accept karein.

Project root se PowerShell mein chalayein. `assets/secure.json` local ignored file hai aur Flutter ise bundle karta hai. Public-safe [`secure.example.json`](assets/secure.example.json) mein blank key example diya hai; local setup ke liye isse `secure.json` ke naam se copy karein, ya neeche ka command chalayein. Apni admin key app ki Settings mein bhar sakte hain. Real admin key ko Git mein commit na karein.

```powershell
cd .\Flutter_App_IOT_ESP32
flutter doctor
if (!(Test-Path assets/secure.json)) { Set-Content assets/secure.json '{}' -Encoding ascii }
flutter pub get
flutter devices
flutter run -d YOUR_DEVICE_ID
```

`YOUR_DEVICE_ID` ko `flutter devices` mein dikhne wale phone ID se badlein. Release APK ke liye isi folder mein `flutter build apk --release` chalayein. Output `build/app/outputs/flutter-apk/app-release.apk` mein milega.

## Phone par pehla connection

1. **Settings** mein backend URL daalein, jaise `http://192.168.1.42:3000`. Apne PC ka IPv4 use karein. App har request ka path khud jodti hai.
2. **Admin API Key (X-Admin-Key)** mein backend ki `.env` wali key daalein aur **Save** karein. URL aur key app mein save ho jaate hain. **Test Connection** public health endpoint check karta hai.
3. **Devices** kholein. Yahan device list ya empty state milne se admin access confirm hota hai. **Register** se naya board add karein aur uski ID/token [firmware](../esp_32/README.md) mein copy karein.
4. **Home** par device select karke last reported readings aur output dekhein. **Admin** mein registry, token, device metadata aur API docs milte hain. Delete karne par us board ka token bhi invalid ho jata hai.

## App code mein badlav

| Kaam                                        | Source                                                                                                                                          |
| ------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------- |
| Screen ya UI behavior                       | [lib/modules](lib/modules) mein screen aur uska GetX controller                                                                                 |
| Navigation aur shared backend configuration | [lib/app](lib/app) mein routes, bindings aur controllers                                                                                        |
| API method, path ya response mapping        | [API provider](lib/data/providers/iot_api_provider.dart), [repository](lib/data/repositories/iot_repository.dart) aur [models](lib/data/models) |
| URL, credentials aur headers                | [Settings storage](lib/core/storage/settings_storage.dart) aur [network client](lib/core/network/dio_client.dart)                               |

Naya backend call add karte waqt [API contract](../esp32-iot-backend/README.md) ka method, header aur response shape milayein. Phone ka saved URL Settings se change hota hai. App ko rebuild karne ki zarurat sirf code/asset changes par hai. App folder se `flutter analyze` aur `flutter test` chalayein.
