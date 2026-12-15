# ESP32 Multi-Device IoT Backend

Local-first Node.js + Express REST backend for multiple ESP32 devices.

## Included

- Modular Express structure: routes, controllers, services, middleware, config and data.
- In-memory latest sensor readings, output state and pending commands.
- Local device registry persisted in `data/registeredDevices.json` so device IDs/tokens survive backend restarts.
- Multiple device registration using automatically generated unique device IDs.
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

## Start the backend on Windows

From this backend folder, use PowerShell with Node.js 18+ and npm installed.

```powershell
npm.cmd ci
notepad .env
```

Create or edit `.env` beside `server.js`; [`.env.example`](.env.example) lists all supported settings. Copy its contents and use your own private value for `ADMIN_API_KEY`. Keep `.env` out of Git.

```dotenv
HOST=0.0.0.0
PORT=3000
ADMIN_API_KEY=YOUR_PRIVATE_ADMIN_KEY
```

Run `npm.cmd start` and leave that terminal open. For development, `npm.cmd run dev` restarts Node when source files change. Restart the process after editing `.env`. Open `http://localhost:3000/api/health` on the PC. For mobile and ESP32 access, follow the [Windows ipconfig and phone setup](../README.md).

## Authentication model

- Admin/Flutter calls use header: `X-Admin-Key: <ADMIN_API_KEY>`.
- Each ESP32 uses its own header: `Authorization: Bearer <DEVICE_TOKEN>`.
- Register a device once with the admin key using its name and location. The backend generates its device ID and token. Copy the returned ID and token into the matching ESP32; the ID is used in the ESP32 API URL and the token for authentication. The admin registry endpoint can retrieve stored tokens later.

> Security note: The admin key is suitable for local development/testing, not a production mobile app secret. A key embedded in a distributed Flutter app can be extracted. Before real deployment, add user login, per-user authorization and secure token lifecycle.

## API quick reference

The paths below are relative to the backend origin, for example `http://192.168.1.42:3000`. Replace `<DEVICE_ID>` and `<COMMAND_ID>` with values returned by registration and command creation. Send JSON bodies with `Content-Type: application/json`.

Public routes also include `GET /` for server information and `GET /docs` for a plain-text route list. Device and status routes return `{"success":true,"data":...}`. Errors use `{"success":false,"error":"..."}`. The health route returns `success`, `status` and `timestamp` at the top level.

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
  "name": "Bedroom Controller",
  "location": "Bedroom"
}
```

The response returns an automatically generated `deviceId` (for example `ESP32-A1B2C3D4E5F6`) and a unique `token`. Copy both into the matching ESP32 configuration and save the token securely. For backwards compatibility, an explicit `deviceId` is still accepted, but new registrations should omit it.

Register every ESP32 separately.

### 3. View the registered-device registry (admin)

`GET /api/devices/registry`

Header: `X-Admin-Key: <ADMIN_API_KEY>`

Returns every registered device's ID, name, location, creation time, and device token. This endpoint is admin-only because device tokens authorize ESP32 requests. The existing `GET /api/devices` status endpoint remains unchanged and does not expose tokens.

### 4. Update a device (admin)

`PATCH /api/devices/<DEVICE_ID>`

Header: `X-Admin-Key: <ADMIN_API_KEY>`

Body may contain `name`, `location`, or both. The device ID and token remain unchanged.

```json
{
  "name": "Bedroom Controller",
  "location": "Upstairs bedroom"
}
```

### 5. Delete a device and its related data (admin)

`DELETE /api/devices/<DEVICE_ID>`

Header: `X-Admin-Key: <ADMIN_API_KEY>`

Removes the device registration, its stored token, sensor/output state, and related in-memory commands, and deletes the registration from the local registry file.

### 6. Upload telemetry (ESP32)

`POST /api/devices/<DEVICE_ID>/telemetry`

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

### 7. Heartbeat (ESP32)

`POST /api/devices/<DEVICE_ID>/heartbeat`

Headers: `Authorization: Bearer <DEVICE_TOKEN>`

Body may be `{}`. The included sketch sends a heartbeat every 5 seconds. A device is marked offline when no heartbeat/telemetry is received for more than 15 seconds.

### 8. Read all devices (Flutter/admin)

`GET /api/devices`

Header: `X-Admin-Key: <ADMIN_API_KEY>`

### 9. Read combined status (Flutter/admin)

`GET /api/status`

Header: `X-Admin-Key: <ADMIN_API_KEY>`

### 10. Read one device (Flutter/admin)

`GET /api/devices/<DEVICE_ID>`

Header: `X-Admin-Key: <ADMIN_API_KEY>`

### 11. Queue LED/FAN command (Flutter/admin)

`POST /api/devices/<DEVICE_ID>/commands`

Header: `X-Admin-Key: <ADMIN_API_KEY>`

Body:

```json
{
  "device": "led",
  "state": "ON"
}
```

`device` is `led` or `fan`; `state` is `ON` or `OFF`. The API returns `202 Accepted` and a command ID. This means queued, **not yet executed**.

### 12. Poll pending commands (ESP32)

`GET /api/devices/<DEVICE_ID>/commands/pending`

Header: `Authorization: Bearer <DEVICE_TOKEN>`

The included sketch polls every 10 seconds while connected. Execute each command, then acknowledge it.

### 13. Acknowledge command (ESP32)

`POST /api/devices/<DEVICE_ID>/commands/<COMMAND_ID>/ack`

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

### 14. Report actual output state (ESP32)

`POST /api/devices/<DEVICE_ID>/state`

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

## Try the API in PowerShell

With the server running, open a second PowerShell terminal. These commands create a **new demo registration** and simulate its board. The admin key is the value saved in the backend's `.env`.

```powershell
$base = 'http://localhost:3000'
$admin = @{ 'X-Admin-Key' = (Read-Host 'Enter your local ADMIN_API_KEY') }
$json = 'application/json'
Invoke-RestMethod "$base/api/health"

$registration = Invoke-RestMethod "$base/api/devices" -Method Post -Headers $admin -ContentType $json -Body '{"name":"Demo Board","location":"Desk"}'
$device = "$base/api/devices/$($registration.data.deviceId)"
$board = @{ Authorization = "Bearer $($registration.data.token)" }
Invoke-RestMethod "$device/telemetry" -Method Post -Headers $board -ContentType $json -Body '{"sensors":{"temperature":28.5,"distance":45.2},"outputs":{"led":false,"fan":false}}'
Invoke-RestMethod $device -Headers $admin

$queued = Invoke-RestMethod "$device/commands" -Method Post -Headers $admin -ContentType $json -Body '{"device":"led","state":"ON"}'
Invoke-RestMethod "$device/commands/pending" -Headers $board
Invoke-RestMethod "$device/commands/$($queued.data.commandId)/ack" -Method Post -Headers $board -ContentType $json -Body '{"success":true}'
Invoke-RestMethod "$device/state" -Method Post -Headers $board -ContentType $json -Body '{"outputs":{"led":true}}'
(Invoke-RestMethod $device -Headers $admin).data.outputs
```

Run the poll and ACK within the default 30-second command lifetime. The final read should show `led = True` and `fan = False`. A real board sends the ACK after switching its relay. The included sketch sends `status`, `device` and `state` in its success ACK. The backend treats an ACK as executed unless `success` is explicitly `false`. Only a state or telemetry report updates the output snapshot.

For Postman, import the [collection](examples/ESP32-IoT-Backend.postman_collection.json) and set its `baseUrl` and `adminKey` variables. Registration fills `deviceId` and `deviceToken`. Queuing a command fills `commandId`. The delete request is skipped unless you set `confirmDelete` to `true`.

## Runtime and code guide

- **Registration** persists IDs, names, locations and tokens in `data/registeredDevices.json`. This file contains credentials. Sensor values, output snapshots and the command queue live in memory and reset on restart.
- **Presence and expiry** use `DEVICE_OFFLINE_AFTER_SECONDS` (default 15), `HEARTBEAT_INTERVAL_SECONDS` (backend monitor interval, default 5) and `COMMAND_TTL_SECONDS` (default 30). The [firmware guide](../esp_32/README.md) lists the actual board polling and reporting intervals.
- **Changes to an endpoint** start in [routes](routes) for path and auth, [controllers](controllers) for validation and HTTP response, and [services](services) for behavior. [memoryStore.js](data/memoryStore.js) owns device/command data. Update the Flutter provider or sketch when changing a contract they consume.
- **Common errors** include `400` for invalid metadata or payload fields, `401` for a missing or mismatched credential, `404` for an unknown device on a device-authenticated call, and `409` when registering a duplicate explicit ID.
- **Local deployment** uses HTTP and a shared admin key. Keep registry responses and keys on your trusted LAN. The admin key grants access to device tokens and deletion.
