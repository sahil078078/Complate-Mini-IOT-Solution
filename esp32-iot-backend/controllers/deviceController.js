const deviceService = require("../services/deviceService");
const { ok, badRequest } = require("../utils/response");

function register(req, res, next) {
  const { deviceId, name, location } = req.body || {};
  if (deviceId !== undefined && (typeof deviceId !== "string" || !/^[A-Za-z0-9_-]{3,64}$/.test(deviceId))) {
    return badRequest(res, "deviceId must contain 3-64 letters, numbers, _ or -");
  }
  if (name !== undefined && (typeof name !== "string" || !name.trim() || name.trim().length > 100)) {
    return badRequest(res, "name must be a non-empty string of at most 100 characters");
  }
  if (!deviceId && !name) {
    return badRequest(res, "name is required when deviceId is generated");
  }
  if (location !== undefined && (typeof location !== "string" || location.length > 200)) {
    return badRequest(res, "location must be a string of at most 200 characters");
  }
  try {
    const device = deviceService.registerDevice({
      deviceId,
      name: name?.trim(),
      location: location?.trim()
    });
    return ok(res, {
      deviceId: device.deviceId,
      name: device.name,
      location: device.location,
      token: device.token,
      message: "Save this token securely. Admins can retrieve it from GET /api/devices/registry."
    }, 201);
  } catch (err) {
    next(err);
  }
}

function list(_req, res) {
  return ok(res, deviceService.listDeviceStatuses());
}

function registry(_req, res) {
  return ok(res, deviceService.listAdminDevices());
}

function update(req, res, next) {
  const { name, location } = req.body || {};
  const updates = {};
  if (name !== undefined) {
    if (typeof name !== "string" || !name.trim() || name.trim().length > 100) {
      return badRequest(res, "name must be a non-empty string of at most 100 characters");
    }
    updates.name = name.trim();
  }
  if (location !== undefined) {
    if (typeof location !== "string" || location.length > 200) {
      return badRequest(res, "location must be a string of at most 200 characters");
    }
    updates.location = location.trim();
  }
  if (Object.keys(updates).length === 0) {
    return badRequest(res, "Provide at least one field to update: name or location");
  }

  try {
    const device = deviceService.updateDevice(req.params.deviceId, updates);
    if (!device) return res.status(404).json({ success: false, error: "Device not found" });
    return ok(res, device);
  } catch (err) {
    next(err);
  }
}

function remove(req, res, next) {
  try {
    const deleted = deviceService.deleteDevice(req.params.deviceId);
    if (!deleted) return res.status(404).json({ success: false, error: "Device not found" });
    return ok(res, { deviceId: req.params.deviceId, message: "Device and related data deleted" });
  } catch (err) {
    next(err);
  }
}

function getOne(req, res) {
  const device = deviceService.getDeviceStatus(req.params.deviceId);
  if (!device) return res.status(404).json({ success: false, error: "Device not found" });
  return ok(res, device);
}

module.exports = { register, list, registry, update, remove, getOne };
