const sensorService = require("../services/sensorService");
const { ok, badRequest } = require("../utils/response");

function telemetry(req, res) {
  try {
    const updated = sensorService.updateTelemetry(req.device, req.body || {});
    return ok(res, {
      deviceId: updated.deviceId,
      sensors: updated.sensors,
      outputs: updated.outputs,
      lastTelemetryAt: updated.lastTelemetryAt
    });
  } catch (err) {
    return badRequest(res, err.message);
  }
}

function heartbeat(req, res) {
  req.device.lastSeenAt = new Date().toISOString();
  req.device.connected = true;
  return ok(res, { deviceId: req.device.deviceId, connected: true, lastSeenAt: req.device.lastSeenAt });
}

function reportState(req, res) {
  try {
    const updated = sensorService.updateOutputState(req.device, req.body?.outputs || {});
    return ok(res, { deviceId: updated.deviceId, outputs: updated.outputs });
  } catch (err) {
    return badRequest(res, err.message);
  }
}

module.exports = { telemetry, heartbeat, reportState };
