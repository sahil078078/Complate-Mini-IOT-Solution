const router = require("express").Router();
const controller = require("../controllers/deviceController");
const { requireAdmin } = require("../middleware/adminAuth");

router.post("/", requireAdmin, controller.register);
router.get("/", requireAdmin, controller.list);
router.get("/:deviceId", requireAdmin, controller.getOne);

module.exports = router;
