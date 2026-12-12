const config = require("../config/config");

function requireAdmin(req, res, next) {
  const supplied = req.get("X-Admin-Key");
  if (!supplied || supplied !== config.adminApiKey) {
    return res.status(401).json({ success: false, error: "Missing or invalid X-Admin-Key" });
  }
  next();
}

module.exports = { requireAdmin };
