const router = require("express").Router();
const controller = require("../controllers/deviceController");
const { requireAdmin } = require("../middleware/adminAuth");

router.post("/", requireAdmin, controller.register);
router.get("/registry", requireAdmin, controller.registry);
router.get("/", requireAdmin, controller.list);
router.patch("/:deviceId", requireAdmin, controller.update);
router.delete("/:deviceId", requireAdmin, controller.remove);
router.get("/:deviceId", requireAdmin, controller.getOne);

module.exports = router;
