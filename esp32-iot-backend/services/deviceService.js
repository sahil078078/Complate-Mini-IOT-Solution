const store = require("../data/memoryStore");

function registerDevice(payload) {
  return store.createDevice(payload);
}

function getDeviceStatus(deviceId) {
  const device = store.getDevice(deviceId);
  return store.publicDevice(device);
}

function listDeviceStatuses() {
  return store.listDevices();
}

function markSeen(device) {
  device.lastSeenAt = new Date().toISOString();
  device.connected = true;
}

module.exports = { registerDevice, getDeviceStatus, listDeviceStatuses, markSeen };
