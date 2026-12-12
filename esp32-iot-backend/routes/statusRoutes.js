const router = require("express").Router();
const controller = require("../controllers/statusController");
const { requireAdmin } = require("../middleware/adminAuth");

router.get("/", requireAdmin, controller.all);

module.exports = router;
