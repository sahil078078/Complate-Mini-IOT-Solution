function ok(res, data, status = 200) {
  return res.status(status).json({ success: true, data });
}

function badRequest(res, message) {
  return res.status(400).json({ success: false, error: message });
}

module.exports = { ok, badRequest };
