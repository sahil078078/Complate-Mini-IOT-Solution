const { markSeen } = require("./deviceService");

function updateTelemetry(device, payload) {
  const now = new Date().toISOString();

  if (payload.sensors?.temperature !== undefined) {
    const value = Number(payload.sensors.temperature);
    if (!Number.isFinite(value)) throw new Error("sensors.temperature must be a number");
    device.sensors.temperature = { value, unit: "C", updatedAt: now };
  }

  if (payload.sensors?.distance !== undefined) {
    const value = Number(payload.sensors.distance);
    if (!Number.isFinite(value) || value < 0) throw new Error("sensors.distance must be a non-negative number");
    device.sensors.distance = { value, unit: "cm", updatedAt: now };
  }

  if (payload.outputs) {
    for (const key of ["led", "fan"]) {
      if (payload.outputs[key] !== undefined) {
        if (typeof payload.outputs[key] !== "boolean") {
          throw new Error(`outputs.${key} must be true or false`);
        }
        device.outputs[key] = payload.outputs[key];
      }
    }
  }

  if (payload.firmware !== undefined) device.firmware = String(payload.firmware);
  device.lastTelemetryAt = now;
  markSeen(device);
  return device;
}

function updateOutputState(device, outputs) {
  for (const key of ["led", "fan"]) {
    if (outputs[key] !== undefined) {
      if (typeof outputs[key] !== "boolean") throw new Error(`${key} must be true or false`);
      device.outputs[key] = outputs[key];
    }
  }
  markSeen(device);
  return device;
}

module.exports = { updateTelemetry, updateOutputState };
