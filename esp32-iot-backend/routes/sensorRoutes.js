const router = require("express").Router();
const controller = require("../controllers/sensorController");
const { requireDevice } = require("../middleware/deviceAuth");

router.post("/:deviceId/telemetry", requireDevice, controller.telemetry);
router.post("/:deviceId/heartbeat", requireDevice, controller.heartbeat);
router.post("/:deviceId/state", requireDevice, controller.reportState);

module.exports = router;
