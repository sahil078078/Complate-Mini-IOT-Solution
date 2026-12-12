const { getDevice } = require("../data/memoryStore");

function requireDevice(req, res, next) {
  const device = getDevice(req.params.deviceId);
  if (!device) {
    return res.status(404).json({ success: false, error: "Device not registered" });
  }

  const header = req.get("Authorization") || "";
  const token = header.startsWith("Bearer ") ? header.slice(7) : "";
  if (!token || token !== device.token) {
    return res.status(401).json({ success: false, error: "Missing or invalid device token" });
  }

  req.device = device;
  next();
}

module.exports = { requireDevice };
