const express = require('express');
const router = express.Router();
const vehicleController = require('../controllers/vehicleController');
const { verifyToken } = require('../middleware/auth');

router.use(verifyToken);

router.get('/', vehicleController.getVehicles);
router.post('/', vehicleController.createVehicle);
router.get('/:id', vehicleController.getVehicleById);
router.put('/:id', vehicleController.updateVehicle);
router.delete('/:id', vehicleController.deleteVehicle);

// Kontrol IoT ESP32 (Buzzer, Cari Motor, Mode Parkir, Speed Limit, Servis Oli 2000 km)
router.post('/:id/buzzer-off', vehicleController.queueBuzzerOff);
router.post('/:id/buzzer-test', vehicleController.queueBuzzerTest);
router.post('/:id/find-bike', vehicleController.queueFindBike);
router.post('/:id/parking-mode', vehicleController.queueParkingMode);
router.post('/:id/speed-limit', vehicleController.queueSpeedLimit);
router.post('/:id/reset-oil', vehicleController.queueResetOil);
router.post('/:id/reset-odo', vehicleController.queueResetOdo);
router.post('/:id/reset-trip', vehicleController.queueResetTrip);
router.post('/:id/simulate-oil', vehicleController.queueSimulateOil);
router.post('/:id/shake-sensitivity', vehicleController.queueShakeSensitivity);
router.post('/:id/simulate-shake', vehicleController.queueSimulateShake);
router.post('/:id/simulate-move', vehicleController.queueSimulateMove);
router.delete('/:id/history', vehicleController.clearHistory);

module.exports = router;
