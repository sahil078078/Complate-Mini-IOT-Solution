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

function listAdminDevices() {
  return store.listAdminDevices();
}

function updateDevice(deviceId, updates) {
  const device = store.updateDevice(deviceId, updates);
  return store.adminDevice(device);
}

function deleteDevice(deviceId) {
  return store.deleteDevice(deviceId);
}

function markSeen(device) {
  device.lastSeenAt = new Date().toISOString();
  device.connected = true;
}

module.exports = {
  registerDevice, getDeviceStatus, listDeviceStatuses, listAdminDevices,
  updateDevice, deleteDevice, markSeen
};
