const config = require("../config/config");
const store = require("../data/memoryStore");

function startHeartbeatMonitor() {
  setInterval(() => {
    const now = Date.now();
    for (const device of store.devices.values()) {
      if (!device.lastSeenAt) {
        device.connected = false;
        continue;
      }
      const ageSeconds = (now - new Date(device.lastSeenAt).getTime()) / 1000;
      device.connected = ageSeconds <= config.offlineAfterSeconds;
    }
    store.expireCommands();
  }, Math.max(1000, config.heartbeatIntervalSeconds * 1000)).unref();
}

module.exports = { startHeartbeatMonitor };
