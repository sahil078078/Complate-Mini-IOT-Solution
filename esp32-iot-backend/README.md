# ESP32 Multi-Device IoT Backend

Local-first Node.js + Express REST backend for multiple ESP32 devices.

## Included

- Modular Express structure: routes, controllers, services, middleware, config and data.
- In-memory latest sensor readings, output state and pending commands.
- Local device registry persisted in `data/registeredDevices.json` so device IDs/tokens survive backend restarts.
- Multiple device registration using unique device IDs.
- Per-device bearer token authentication.
- Admin API key for Flutter/admin operations.
- NTC temperature and ultrasonic distance telemetry.
- LED/FAN command queue with acknowledgement and expiry.
- Heartbeat and online/offline status.
- Local network binding (`0.0.0.0`).
- CORS enabled for local Flutter/web development.

## Requirements

- Node.js 18 or newer
- Windows, macOS or Linux
- PC and ESP32 on the same Wi-Fi/LAN for local communication

## Setup

1. Extract the ZIP.
2. Open a terminal inside this folder.
3. Install dependencies:

   ```bash
   npm install
   ```

4. Copy `.env.example` to `.env`.
5. Change `ADMIN_API_KEY` in `.env` to a long random value.
6. Start:

   ```bash
   npm start
   ```

7. Test on the host computer:

   `http://localhost:3000/api/health`

The backend listens on `0.0.0.0`, so devices on the same LAN can reach it using the host PC's LAN IP, for example `http://192.168.2.10:3000`. Find the actual IP on Windows using `ipconfig`.

For Windows Firewall, allow Node.js on your **Private** network only. Do not expose this prototype directly to the public internet.

## Authentication model

- Admin/Flutter calls use header: `X-Admin-Key: <ADMIN_API_KEY>`.
- Each ESP32 uses its own header: `Authorization: Bearer <DEVICE_TOKEN>`.
- Register a device once with the admin key. The response contains its device token. Save it in ESP32 NVS/Preferences. The backend stores it in RAM, so after a backend restart devices must be registered again in this prototype. See the memory-storage limitation below.

> Security note: The admin key is suitable for local development/testing, not a production mobile app secret. A key embedded in a distributed Flutter app can be extracted. Before real deployment, add user login, per-user authorization and secure token lifecycle.

## API quick reference

Base URL: `http://<BACKEND-LAN-IP>:3000`

### 1. Health check

`GET /api/health`

No authentication.

### 2. Register a device (admin)

`POST /api/devices`

Headers:
- `Content-Type: application/json`
- `X-Admin-Key: <ADMIN_API_KEY>`

Body:
```json
{
  "deviceId": "ESP32-001",
  "name": "Bedroom Controller",
  "location": "Bedroom"
}
```

The response returns a unique device `token`. Save it securely in the matching ESP32. The token is returned only during registration. Device IDs may contain letters, numbers, hyphens and underscores.

Register every ESP32 separately.

### 3. Upload telemetry (ESP32)

`POST /api/devices/ESP32-001/telemetry`

Headers:
- `Content-Type: application/json`
- `Authorization: Bearer <DEVICE_TOKEN>`

Body:
```json
{
  "sensors": {
    "temperature": 28.5,
    "distance": 45.2
  },
  "outputs": {
    "led": true,
    "fan": false
  },
  "firmware": "1.0.0"
}
```

Temperature is in Celsius; distance is in centimetres. `sensors` and `outputs` may be partially supplied. Output values must be JSON booleans.

### 4. Heartbeat (ESP32)

`POST /api/devices/ESP32-001/heartbeat`

Headers: `Authorization: Bearer <DEVICE_TOKEN>`

Body may be `{}`. Recommended interval: 5 seconds. A device is marked offline when no heartbeat/telemetry is received for more than 15 seconds.

### 5. Read all devices (Flutter/admin)

`GET /api/devices`

Header: `X-Admin-Key: <ADMIN_API_KEY>`

### 6. Read combined status (Flutter/admin)

`GET /api/status`

Header: `X-Admin-Key: <ADMIN_API_KEY>`

### 7. Read one device (Flutter/admin)

`GET /api/devices/ESP32-001`

Header: `X-Admin-Key: <ADMIN_API_KEY>`

### 8. Queue LED/FAN command (Flutter/admin)

`POST /api/devices/ESP32-001/commands`

Header: `X-Admin-Key: <ADMIN_API_KEY>`

Body:
```json
{
  "device": "led",
  "state": "ON"
}
```

`device` is `led` or `fan`; `state` is `ON` or `OFF`. The API returns `202 Accepted` and a command ID. This means queued, **not yet executed**.

### 9. Poll pending commands (ESP32)

`GET /api/devices/ESP32-001/commands/pending`

Header: `Authorization: Bearer <DEVICE_TOKEN>`

ESP32 should poll approximately every 1-2 seconds when connected. Execute each command, then acknowledge it.

### 10. Acknowledge command (ESP32)

`POST /api/devices/ESP32-001/commands/<COMMAND_ID>/ack`

Header: `Authorization: Bearer <DEVICE_TOKEN>`

Success body:
```json
{ "success": true }
```

Failure body:
```json
{ "success": false, "error": "Relay driver fault" }
```

After applying a command, ESP32 should also report actual outputs via `/state` or the next `/telemetry` request.

### 11. Report actual output state (ESP32)

`POST /api/devices/ESP32-001/state`

Header: `Authorization: Bearer <DEVICE_TOKEN>`

Body:
```json
{
  "outputs": {
    "led": true,
    "fan": false
  }
}
```

## Suggested ESP32 timing

- Wi-Fi reconnect: retry with backoff; do not block sensor sampling.
- Telemetry: every 5 seconds.
- Heartbeat: every 5 seconds if telemetry is not being sent.
- Command polling: every 1-2 seconds.
- Backend offline threshold: 15 seconds.
- Command expiry: 30 seconds by default.

Do not send heartbeat and telemetry as separate requests every 5 seconds unless necessary; a successful telemetry request already updates `lastSeenAt`. A separate heartbeat is useful when telemetry is sent less often.

## Wi-Fi provisioning boundary

Wi-Fi provisioning happens on the ESP32, not inside this Node.js backend:

1. ESP32 starts a temporary setup Access Point when it has no valid Wi-Fi credentials or cannot reconnect after its configured retry policy.
2. Flutter connects to that AP and sends SSID/password directly to the ESP32's local setup endpoint; alternatively, the user connects manually and opens the ESP32 captive/configuration portal.
3. ESP32 saves credentials in NVS/Preferences, attempts the new network, and reports to the backend after joining the LAN.
4. On successful provisioning, ESP32 uses its preconfigured backend LAN URL and its device token.

This ZIP includes the backend APIs and integration contract; it does not include a compiled ESP32 firmware or Flutter app. Those are separate projects to implement against these documented endpoints.

## Local network / recovery notes

- Give the backend host a DHCP reservation in the router, so its LAN IP remains stable.
- Use the host's LAN IP in ESP32 firmware, not `localhost` (`localhost` on ESP32 means the ESP32 itself).
- Keep PC, phone and ESP32 on the same LAN for local-only operation.
- Configure Windows/Linux/macOS to start Node on boot using an OS service or process manager after the backend is validated.
- Router power loss interrupts network communication. ESP32 should keep local sensor/automation logic running and reconnect when Wi-Fi returns.
- Use safe output defaults on ESP32 boot; do not blindly restore fan ON after power failure.
- If the backend process restarts, this in-memory prototype loses device registrations, tokens, commands and latest readings. Re-register devices and re-sync their state, or upgrade to persistent storage before relying on unattended recovery.

## Important prototype limitations

This is a working development foundation, not a hardened production system:
- Live sensor readings, output snapshots and pending commands reset on every backend restart. Devices automatically reconnect and republish their latest state.
- Device IDs and tokens are saved in `data/registeredDevices.json`; protect this file and back it up. The initial device token must also be saved securely in ESP32 NVS/Preferences.
- Admin key is a shared local-development credential.
- No TLS, user accounts, audit log, database, OTA, MQTT or remote access.
- For production, add persistent device credentials, TLS, user authentication/authorization, rate limiting, audit logs and secure remote access.

## Test with curl

Set your key and replace the sample values:

```bash
curl http://localhost:3000/api/health

curl -X POST http://localhost:3000/api/devices \
  -H "Content-Type: application/json" \
  -H "X-Admin-Key: YOUR_ADMIN_KEY" \
  -d "{\"deviceId\":\"ESP32-001\",\"name\":\"Bedroom\",\"location\":\"Bedroom\"}"
```

Copy the returned device token, then:

```bash
curl -X POST http://localhost:3000/api/devices/ESP32-001/telemetry \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer YOUR_DEVICE_TOKEN" \
  -d "{\"sensors\":{\"temperature\":28.5,\"distance\":45.2},\"outputs\":{\"led\":true,\"fan\":false}}"
```
