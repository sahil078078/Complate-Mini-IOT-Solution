const config = require("../config/config");
const store = require("../data/memoryStore");

function createCommand(deviceId, device, state) {
  return store.enqueueCommand(deviceId, device, state, config.commandTtlSeconds);
}

function pendingCommands(deviceId) {
  return store.getPendingCommands(deviceId);
}

function acknowledge(deviceId, commandId, result) {
  return store.acknowledgeCommand(deviceId, commandId, result);
}

module.exports = { createCommand, pendingCommands, acknowledge };
