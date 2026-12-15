const crypto = require("crypto");
const fs = require("fs");
const path = require("path");

const devices = new Map();
const commands = new Map();

// Persist only device identity/credentials so devices remain registered after a
// backend restart. Live telemetry and queued commands remain in memory.
const registryFile = path.join(__dirname, "registeredDevices.json");

function loadRegistry() {
  try {
    if (!fs.existsSync(registryFile)) return;
    const saved = JSON.parse(fs.readFileSync(registryFile, "utf8"));
    for (const item of saved) {
      devices.set(item.deviceId, {
        ...item,
        lastSeenAt: null,
        connected: false,
        sensors: {
          temperature: { value: null, unit: "C", updatedAt: null },
          distance: { value: null, unit: "cm", updatedAt: null }
        },
        outputs: { led: false, fan: false },
        lastTelemetryAt: null
      });
    }
    console.log(`Loaded ${devices.size} registered device(s).`);
  } catch (error) {
    console.error("Could not load device registry:", error.message);
  }
}

function saveRegistry() {
  const registry = [...devices.values()].map(d => ({
    deviceId: d.deviceId,
    name: d.name,
    location: d.location,
    token: d.token,
    createdAt: d.createdAt
  }));
  fs.writeFileSync(registryFile, JSON.stringify(registry, null, 2), "utf8");
}

function generateDeviceId() {
  let deviceId;
  do {
    deviceId = `ESP32-${crypto.randomBytes(6).toString("hex").toUpperCase()}`;
  } while (devices.has(deviceId));
  return deviceId;
}

loadRegistry();

function createDevice({ deviceId, name, location = "", token }) {
  deviceId = deviceId || generateDeviceId();
  if (devices.has(deviceId)) {
    const error = new Error(`Device '${deviceId}' already exists`);
    error.status = 409;
    throw error;
  }

  const now = new Date().toISOString();
  const device = {
    deviceId,
    name: name || deviceId,
    location,
    token: token || crypto.randomBytes(32).toString("hex"),
    createdAt: now,
    lastSeenAt: null,
    connected: false,
    sensors: {
      temperature: { value: null, unit: "C", updatedAt: null },
      distance: { value: null, unit: "cm", updatedAt: null }
    },
    outputs: { led: false, fan: false },
    lastTelemetryAt: null,
    firmware: null
  };
  devices.set(deviceId, device);
  saveRegistry();
  return device;
}

function publicDevice(device) {
  if (!device) return null;
  const { token, ...safe } = device;
  return JSON.parse(JSON.stringify(safe));
}

function getDevice(deviceId) { return devices.get(deviceId) || null; }
function listDevices() { return [...devices.values()].map(publicDevice); }

function adminDevice(device) {
  if (!device) return null;
  return {
    deviceId: device.deviceId,
    name: device.name,
    location: device.location,
    token: device.token,
    createdAt: device.createdAt
  };
}

function listAdminDevices() { return [...devices.values()].map(adminDevice); }

function updateDevice(deviceId, updates) {
  const device = getDevice(deviceId);
  if (!device) return null;

  const previous = { name: device.name, location: device.location };
  if (Object.hasOwn(updates, "name")) device.name = updates.name;
  if (Object.hasOwn(updates, "location")) device.location = updates.location;

  try {
    saveRegistry();
  } catch (error) {
    Object.assign(device, previous);
    throw error;
  }
  return device;
}

function deleteDevice(deviceId) {
  const device = getDevice(deviceId);
  if (!device) return false;

  devices.delete(deviceId);
  try {
    saveRegistry();
  } catch (error) {
    devices.set(deviceId, device);
    throw error;
  }

  for (const [commandId, command] of commands) {
    if (command.deviceId === deviceId) commands.delete(commandId);
  }
  return true;
}

function enqueueCommand(deviceId, device, state, ttlSeconds) {
  const commandId = crypto.randomUUID();
  const now = Date.now();
  const command = {
    commandId, deviceId, device, state,
    status: "pending",
    createdAt: new Date(now).toISOString(),
    expiresAt: new Date(now + ttlSeconds * 1000).toISOString(),
    acknowledgedAt: null,
    error: null
  };
  commands.set(commandId, command);
  return command;
}

function getPendingCommands(deviceId) {
  const now = Date.now();
  return [...commands.values()].filter(c =>
    c.deviceId === deviceId &&
    c.status === "pending" &&
    new Date(c.expiresAt).getTime() > now
  );
}

function acknowledgeCommand(deviceId, commandId, result = {}) {
  const command = commands.get(commandId);
  if (!command || command.deviceId !== deviceId) return null;
  if (command.status !== "pending") return command;
  command.status = result.success === false ? "failed" : "executed";
  command.acknowledgedAt = new Date().toISOString();
  command.error = result.error || null;
  return command;
}

function expireCommands() {
  const now = Date.now();
  for (const command of commands.values()) {
    if (command.status === "pending" && new Date(command.expiresAt).getTime() <= now) {
      command.status = "expired";
    }
  }
}

module.exports = {
  devices, commands, createDevice, publicDevice, getDevice, listDevices,
  adminDevice, listAdminDevices, updateDevice, deleteDevice,
  enqueueCommand, getPendingCommands, acknowledgeCommand, expireCommands
};
