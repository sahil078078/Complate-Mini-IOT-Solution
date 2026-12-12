const commandService = require("../services/commandService");
const { ok, badRequest } = require("../utils/response");

function create(req, res) {
  const { device, state } = req.body || {};
  if (!["led", "fan"].includes(device)) return badRequest(res, "device must be 'led' or 'fan'");
  if (!["ON", "OFF"].includes(state)) return badRequest(res, "state must be 'ON' or 'OFF'");

  const command = commandService.createCommand(req.params.deviceId, device, state);
  return ok(res, command, 202);
}

function pending(req, res) {
  return ok(res, commandService.pendingCommands(req.params.deviceId));
}

function acknowledge(req, res) {
  const { success, error } = req.body || {};
  const command = commandService.acknowledge(req.params.deviceId, req.params.commandId, { success, error });
  if (!command) return res.status(404).json({ success: false, error: "Command not found" });
  return ok(res, command);
}

module.exports = { create, pending, acknowledge };
