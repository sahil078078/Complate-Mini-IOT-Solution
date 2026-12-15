require("dotenv").config?.();

const express = require("express");
const config = require("./config/config");
const deviceRoutes = require("./routes/deviceRoutes");
const sensorRoutes = require("./routes/sensorRoutes");
const commandRoutes = require("./routes/commandRoutes");
const statusRoutes = require("./routes/statusRoutes");
const { notFound, errorHandler } = require("./middleware/errorHandlers");
const { startHeartbeatMonitor } = require("./services/heartbeatService");

const app = express();

app.disable("x-powered-by");
app.use(express.json({ limit: config.maxJsonBody }));

// Lightweight CORS support for local Flutter/web development.
app.use((req, res, next) => {
  res.header("Access-Control-Allow-Origin", "*");
  res.header("Access-Control-Allow-Headers", "Content-Type, Authorization, X-Admin-Key");
  res.header("Access-Control-Allow-Methods", "GET, POST, PATCH, DELETE, OPTIONS");
  if (req.method === "OPTIONS") return res.sendStatus(204);
  next();
});

app.get("/", (_req, res) => {
  res.json({
    name: "ESP32 Multi-Device IoT Backend",
    status: "running",
    apiBase: "/api",
    docs: "/docs"
  });
});

app.get("/api/health", (_req, res) => {
  res.json({ success: true, status: "healthy", timestamp: new Date().toISOString() });
});

app.get("/docs", (_req, res) => {
  res.type("text").send(
    "ESP32 IoT Backend API\n\n" +
    "Admin: X-Admin-Key header\n" +
    "Device: Authorization: Bearer <device-token>\n\n" +
    "POST /api/devices                 Register device (admin)\n" +
    "GET  /api/devices                 List devices (admin)\n" +
    "GET  /api/devices/registry        List registered device IDs, details and tokens (admin)\n" +
    "PATCH /api/devices/:deviceId      Update device name/location (admin)\n" +
    "DELETE /api/devices/:deviceId     Delete device and related data (admin)\n" +
    "GET  /api/devices/:deviceId       Device status (admin)\n" +
    "POST /api/devices/:deviceId/commands  Queue LED/FAN command (admin)\n" +
    "POST /api/devices/:deviceId/telemetry  Upload sensor/output state (device)\n" +
    "POST /api/devices/:deviceId/heartbeat  Heartbeat (device)\n" +
    "POST /api/devices/:deviceId/state      Report actual output state (device)\n" +
    "GET  /api/devices/:deviceId/commands/pending  Poll commands (device)\n" +
    "POST /api/devices/:deviceId/commands/:commandId/ack  Acknowledge command (device)\n" +
    "GET  /api/status                  All device statuses (admin)\n\n" +
    "See README.md for payload examples and ESP32 integration notes."
  );
});

app.use("/api/devices", deviceRoutes);
app.use("/api/devices", sensorRoutes);
app.use("/api/devices", commandRoutes);
app.use("/api/status", statusRoutes);

app.use(notFound);
app.use(errorHandler);

startHeartbeatMonitor();

app.listen(config.port, config.host, () => {
  console.log(`ESP32 IoT Backend running at http://${config.host}:${config.port}`);
  console.log(`For LAN access, use this computer's local IP on port ${config.port}.`);
});
