
/*
  ESP32 SMART HOME IOT FIRMWARE
  Board: ESP32-WROOM-32 DevKit V1
  ESP32 Core: 2.0.17

  Sensors:
    NTC 10K B3950 -> GPIO34
    HC-SR04 TRIG  -> GPIO25
    HC-SR04 ECHO  -> GPIO26 (5V divider required)

  Relays (5V Active LOW):
    CH1 LED -> GPIO32
    CH2 FAN -> GPIO33

  Backend:
    Express REST API
*/

#include <WiFi.h>
#include <HTTPClient.h>
#include <WiFiClientSecure.h>
#include <ArduinoJson.h>
#include <math.h>

// =================================================
// USER CONFIGURATION
// =================================================

// Wi-Fi credentials
const char* WIFI_SSID     = "MASSIVE_4G";
const char* WIFI_PASSWORD = "mtl$9812";

// OPTION A: Local LAN
// Example: http://192.168.2.100:3000


// OPTION B: ngrok HTTPS
// Example: https://your-domain.ngrok-free.app

const char* BACKEND_URL = "http://192.168.29.214:3000"; // ipconfig

// Device registration -> each rooms has its own esp32 and esp32 deviceId 
const char* DEVICE_ID = "ESP32-724FE3D72D98";
const char* DEVICE_TOKEN = "b489bea72ddeb3adc21121ee533fda6a225fdb862a6c0ed476ab0d4217efe603";

// =================================================
// GPIO CONFIGURATION
// =================================================

#define NTC_PIN       34
#define TRIG_PIN      25
#define ECHO_PIN      26

#define RELAY_LED     32
#define RELAY_FAN     33

#define RELAY_ON      LOW
#define RELAY_OFF     HIGH

// =================================================
// TIMING CONFIGURATION
// =================================================

const unsigned long SENSOR_INTERVAL    = 10000;
const unsigned long COMMAND_INTERVAL   = 10000;
const unsigned long HEARTBEAT_INTERVAL = 5000;
const unsigned long TELEMETRY_INTERVAL = 60000;
const unsigned long WIFI_RETRY_INTERVAL = 10000;

unsigned long lastSensorTime = 0;
unsigned long lastCommandTime = 0;
unsigned long lastHeartbeatTime = 0;
unsigned long lastTelemetryTime = 0;
unsigned long lastWiFiRetryTime = 0;

// =================================================
// SENSOR CONFIGURATION
// =================================================

// Assumed NTC configuration
const float NTC_FIXED_RESISTOR = 10000.0;
const float NTC_NOMINAL_RESISTANCE = 10000.0;
const float NTC_BETA = 3950.0;
const float NTC_NOMINAL_TEMP = 298.15;
const float ADC_REFERENCE = 3.3;

// =================================================
// DEVICE STATE
// =================================================

bool ledState = false;
bool fanState = false;

float temperatureC = NAN;
float distanceCM = NAN;

bool sensorDataAvailable = false;

// =================================================
// NETWORK CLIENT
// =================================================

WiFiClient plainClient;
WiFiClientSecure secureClient;

String apiBase;

// =================================================
// RELAY CONTROL
// =================================================

void initializeRelays() {

  // Set OFF level before enabling output mode
  digitalWrite(RELAY_LED, RELAY_OFF);
  digitalWrite(RELAY_FAN, RELAY_OFF);

  pinMode(RELAY_LED, OUTPUT);
  pinMode(RELAY_FAN, OUTPUT);

  ledState = false;
  fanState = false;

  Serial.println("Relays initialized: OFF");
}

void setLED(bool state) {

  if (ledState == state) return;

  ledState = state;

  digitalWrite(
    RELAY_LED,
    state ? RELAY_ON : RELAY_OFF
  );

  Serial.printf("LED: %s\n", state ? "ON" : "OFF");
}

void setFan(bool state) {

  if (fanState == state) return;

  fanState = state;

  digitalWrite(
    RELAY_FAN,
    state ? RELAY_ON : RELAY_OFF
  );

  Serial.printf("FAN: %s\n", state ? "ON" : "OFF");
}

// =================================================
// NTC TEMPERATURE
// =================================================

float readNTCTemperature() {

  uint32_t total = 0;

  // Average 10 ADC readings
  for (int i = 0; i < 10; i++) {
    total += analogRead(NTC_PIN);
  }

  float raw = total / 10.0;

  if (raw <= 1 || raw >= 4094) {
    return NAN;
  }

  float voltage = (raw / 4095.0) * ADC_REFERENCE;

  // Fixed resistor to 3.3V, NTC to GND
  float resistance =
    NTC_FIXED_RESISTOR *
    voltage /
    (ADC_REFERENCE - voltage);

  float steinhart =
    resistance / NTC_NOMINAL_RESISTANCE;

  steinhart = log(steinhart);

  steinhart /= NTC_BETA;

  steinhart += 1.0 / NTC_NOMINAL_TEMP;

  steinhart = 1.0 / steinhart;

  return steinhart - 273.15;
}

// =================================================
// HC-SR04 DISTANCE
// =================================================

float readDistance() {

  digitalWrite(TRIG_PIN, LOW);
  delayMicroseconds(2);

  digitalWrite(TRIG_PIN, HIGH);
  delayMicroseconds(10);
  digitalWrite(TRIG_PIN, LOW);

  // Maximum echo wait: 25ms
  unsigned long duration =
    pulseIn(ECHO_PIN, HIGH, 25000);

  if (duration == 0) {
    return NAN;
  }

  return duration * 0.0343 / 2.0;
}

// =================================================
// SENSOR UPDATE
// =================================================

void updateSensors() {

  temperatureC = readNTCTemperature();
  distanceCM = readDistance();

  sensorDataAvailable =
    !isnan(temperatureC) ||
    !isnan(distanceCM);

  Serial.println("\n--- SENSOR DATA ---");

  Serial.print("Temperature: ");
  Serial.println(temperatureC);

  Serial.print("Distance: ");
  Serial.println(distanceCM);
}

// =================================================
// URL BUILDER
// =================================================

String deviceEndpoint(String path) {

  return apiBase +
    "/api/devices/" +
    DEVICE_ID +
    path;
}

// =================================================
// HTTP REQUEST HELPER
// =================================================

bool performRequest(
  const String& method,
  const String& url,
  const String& body,
  String& response
) {

  if (WiFi.status() != WL_CONNECTED) {
    return false;
  }

  HTTPClient http;

  http.setTimeout(3500);
  http.setReuse(false);

  bool isHTTPS = url.startsWith("https://");

  if (isHTTPS) {
    // Development only.
    // Use certificate validation in production.
    secureClient.setInsecure();

    if (!http.begin(secureClient, url)) {
      return false;
    }

  } else {

    if (!http.begin(plainClient, url)) {
      return false;
    }
  }

  http.addHeader(
    "Authorization",
    String("Bearer ") + DEVICE_TOKEN
  );

  http.addHeader(
    "Content-Type",
    "application/json"
  );

  int code = -1;

  if (method == "GET") {
    code = http.GET();
  }
  else if (method == "POST") {
    code = http.POST(body);
  }

  if (code > 0) {
    response = http.getString();
  }

  http.end();

  Serial.printf(
    "HTTP %s -> %d\n",
    method.c_str(),
    code
  );

  return code >= 200 && code < 300;
}

// =================================================
// HEARTBEAT
// =================================================

void sendHeartbeat() {

  String response;

  String body =
    "{\"firmware\":\"ESP32-IOT-1.0\"}";

  bool success = performRequest(
    "POST",
    deviceEndpoint("/heartbeat"),
    body,
    response
  );

  Serial.println(
    success ? "Heartbeat sent" : "Heartbeat failed"
  );
}

// =================================================
// TELEMETRY
// =================================================

void sendTelemetry() {

  if (!sensorDataAvailable) {
    Serial.println("Telemetry skipped: invalid sensors");
    return;
  }

  StaticJsonDocument<256> doc;

  doc["firmware"] = "ESP32-IOT-1.0";

  JsonObject sensors = doc.createNestedObject("sensors");

  if (!isnan(temperatureC)) {
    sensors["temperature"] = temperatureC;
  }

  if (!isnan(distanceCM)) {
    sensors["distance"] = distanceCM;
  }

  JsonObject outputs = doc.createNestedObject("outputs");

  outputs["led"] = ledState;
  outputs["fan"] = fanState;

  String body;
  serializeJson(doc, body);

  String response;

  bool success = performRequest(
    "POST",
    deviceEndpoint("/telemetry"),
    body,
    response
  );

  Serial.println(
    success ? "Telemetry uploaded" : "Telemetry failed"
  );
}

// =================================================
// COMMAND ACKNOWLEDGEMENT
// =================================================

void acknowledgeCommand(
  const String& commandId,
  const String& device,
  bool state
) {

  if (commandId.length() == 0) {
    Serial.println("ACK skipped: missing command ID");
    return;
  }

  StaticJsonDocument<192> doc;

  doc["status"] = "success";
  doc["device"] = device;
  doc["state"] = state ? "ON" : "OFF";

  String body;
  serializeJson(doc, body);

  String response;

  String path =
    "/commands/" + commandId + "/ack";

  bool success = performRequest(
    "POST",
    deviceEndpoint(path),
    body,
    response
  );

  Serial.println(
    success ? "Command ACK sent" : "Command ACK failed"
  );
}

// =================================================
// COMMAND PARSER
// =================================================

bool getCommandArray(
  JsonDocument& doc,
  JsonArray& commands
) {

  JsonVariant data = doc["data"];

  if (data.is<JsonArray>()) {
    commands = data.as<JsonArray>();
    return true;
  }

  if (data.is<JsonObject>()) {

    if (data["commands"].is<JsonArray>()) {
      commands = data["commands"].as<JsonArray>();
      return true;
    }
  }

  if (doc["commands"].is<JsonArray>()) {
    commands = doc["commands"].as<JsonArray>();
    return true;
  }

  return false;
}

void processCommand(JsonObject command) {

  String commandId = command["commandId"] |
                     command["id"] |
                     command["_id"] |
                     "";

  String device = command["device"] | "";
  String stateText = command["state"] | "";

  device.toLowerCase();
  stateText.toUpperCase();

  bool newState;

  if (stateText == "ON" || stateText == "TRUE") {
    newState = true;
  }
  else if (stateText == "OFF" || stateText == "FALSE") {
    newState = false;
  }
  else {
    Serial.println("Unknown command state");
    return;
  }

  if (device == "led") {
    setLED(newState);
  }
  else if (device == "fan") {
    setFan(newState);
  }
  else {
    Serial.println("Unknown command device");
    return;
  }

  // ACK only after applying the command
  acknowledgeCommand(commandId, device, newState);
}

// =================================================
// CHECK PENDING COMMANDS
// =================================================

void checkPendingCommands() {

  String response;

  bool success = performRequest(
    "GET",
    deviceEndpoint("/commands/pending"),
    "",
    response
  );

  if (!success) {
    Serial.println("Command check failed");
    return;
  }

  StaticJsonDocument<2048> doc;

  DeserializationError error =
    deserializeJson(doc, response);

  if (error) {
    Serial.println("Command JSON parsing failed");
    return;
  }

  JsonArray commands;

  if (!getCommandArray(doc, commands)) {
    Serial.println("No command array found");
    return;
  }

  if (commands.size() == 0) {
    return;
  }

  // Execute commands returned by backend
  for (JsonObject command : commands) {
    processCommand(command);
  }
}

// =================================================
// WIFI CONNECTION
// =================================================

void connectWiFi() {

  WiFi.mode(WIFI_STA);
  WiFi.setAutoReconnect(true);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

  Serial.print("Connecting to Wi-Fi");

  unsigned long started = millis();

  while (
    WiFi.status() != WL_CONNECTED &&
    millis() - started < 15000
  ) {
    delay(250);
    Serial.print(".");
  }

  Serial.println();

  if (WiFi.status() == WL_CONNECTED) {

    Serial.println("Wi-Fi connected");
    Serial.print("ESP32 IP: ");
    Serial.println(WiFi.localIP());

  } else {

    Serial.println("Wi-Fi connection pending");
  }
}

// =================================================
// SETUP
// =================================================

void setup() {

  Serial.begin(115200);

  initializeRelays();

  pinMode(TRIG_PIN, OUTPUT);
  pinMode(ECHO_PIN, INPUT);

  analogReadResolution(12);
  analogSetPinAttenuation(
    NTC_PIN,
    ADC_11db
  );

  apiBase = String(BACKEND_URL);

  while (
    apiBase.endsWith("/")
  ) {
    apiBase.remove(apiBase.length() - 1);
  }

  Serial.println();
  Serial.println("==============================");
  Serial.println("ESP32 SMART HOME IOT");
  Serial.println("==============================");

  Serial.print("Backend: ");
  Serial.println(apiBase);

  Serial.print("Device: ");
  Serial.println(DEVICE_ID);

  connectWiFi();

  // Initial local sensor reading
  updateSensors();
}

// =================================================
// MAIN LOOP
// =================================================

void loop() {

  unsigned long now = millis();

  // -----------------------------------------------
  // Wi-Fi reconnect
  // -----------------------------------------------

  if (WiFi.status() != WL_CONNECTED) {

    if (
      now - lastWiFiRetryTime >=
      WIFI_RETRY_INTERVAL
    ) {

      lastWiFiRetryTime = now;

      Serial.println("Wi-Fi reconnecting...");
      WiFi.reconnect();
    }

    return;
  }

  // -----------------------------------------------
  // Local sensor sampling
  // -----------------------------------------------

  if (
    now - lastSensorTime >=
    SENSOR_INTERVAL
  ) {

    lastSensorTime = now;
    updateSensors();
  }

  // -----------------------------------------------
  // Backend command polling
  // -----------------------------------------------

  if (
    now - lastCommandTime >=
    COMMAND_INTERVAL
  ) {

    lastCommandTime = now;
    checkPendingCommands();
  }

  // -----------------------------------------------
  // Heartbeat
  // -----------------------------------------------

  if (
    now - lastHeartbeatTime >=
    HEARTBEAT_INTERVAL
  ) {

    lastHeartbeatTime = now;
    sendHeartbeat();
  }

  // -----------------------------------------------
  // Telemetry
  // -----------------------------------------------

  if (
    now - lastTelemetryTime >=
    TELEMETRY_INTERVAL
  ) {

    lastTelemetryTime = now;
    sendTelemetry();
  }
}
