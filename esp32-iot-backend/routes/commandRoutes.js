const router = require("express").Router();
const controller = require("../controllers/commandController");
const { requireAdmin } = require("../middleware/adminAuth");
const { requireDevice } = require("../middleware/deviceAuth");

router.post("/:deviceId/commands", requireAdmin, controller.create);
router.get("/:deviceId/commands/pending", requireDevice, controller.pending);
router.post("/:deviceId/commands/:commandId/ack", requireDevice, controller.acknowledge);

module.exports = router;
