const config = {
  port: Number(process.env.PORT || 3000),
  host: process.env.HOST || "0.0.0.0",
  adminApiKey: process.env.ADMIN_API_KEY || "change-me-before-use",
  heartbeatIntervalSeconds: Number(process.env.HEARTBEAT_INTERVAL_SECONDS || 5),
  offlineAfterSeconds: Number(process.env.DEVICE_OFFLINE_AFTER_SECONDS || 15),
  commandTtlSeconds: Number(process.env.COMMAND_TTL_SECONDS || 30),
  maxJsonBody: process.env.MAX_JSON_BODY || "100kb"
};

if (config.adminApiKey === "change-me-before-use") {
  console.warn("WARNING: Set ADMIN_API_KEY in .env before using this backend on a network.");
}

module.exports = config;
