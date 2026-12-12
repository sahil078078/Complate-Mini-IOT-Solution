const deviceService = require("../services/deviceService");
const { ok } = require("../utils/response");

function all(_req, res) {
  return ok(res, {
    count: deviceService.listDeviceStatuses().length,
    devices: deviceService.listDeviceStatuses()
  });
}

module.exports = { all };
