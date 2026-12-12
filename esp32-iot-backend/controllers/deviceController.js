const crypto = require("crypto");
const deviceService = require("../services/deviceService");
const { ok, badRequest } = require("../utils/response");

function register(req, res, next) {
  const { deviceId, name, location } = req.body || {};
  if (!deviceId || typeof deviceId !== "string" || !/^[A-Za-z0-9_-]{3,64}$/.test(deviceId)) {
    return badRequest(res, "deviceId is required (3-64 letters, numbers, _ or -)");
  }
  try {
    const token = crypto.randomBytes(32).toString("hex");
    const device = deviceService.registerDevice({ deviceId, name, location, token });
    return ok(res, {
      deviceId: device.deviceId,
      name: device.name,
      location: device.location,
      token,
      message: "Save this token securely. It is shown only at registration."
    }, 201);
  } catch (err) {
    next(err);
  }
}

function list(_req, res) {
  return ok(res, deviceService.listDeviceStatuses());
}

function getOne(req, res) {
  const device = deviceService.getDeviceStatus(req.params.deviceId);
  if (!device) return res.status(404).json({ success: false, error: "Device not found" });
  return ok(res, device);
}

module.exports = { register, list, getOne };
