const store = require('../config/store');

// GET /api/vehicles
async function getVehicles(req, res, next) {
  try {
    const userId = req.user ? req.user.id : 1;
    const rows = await store.listVehicles(userId);

    const formatted = rows.map(({ vehicle: v, lastPosition: p }) => {
      const liveStatus = store.computeLiveStatus(v);
      return {
        id: v.id,
        userId: v.user_id,
        name: v.name,
        plate: v.plate,
        isMotor: Boolean(v.is_motor),
        status: liveStatus,
        createdAt: v.created_at,
        telemetry: store.formatTelemetry(v),
        lastPosition: p
          ? {
              lat: Number(p.lat),
              lng: Number(p.lng),
              address: p.address || '',
              timestamp: p.timestamp,
              speedKmh: Number(v.speed_kmh || 0),
              odometerKm: Number(v.odometer_km || 0),
              oilKm: Number(v.oil_km || 0),
              satellites: Number(v.satellites || 0),
              buzzerOn: Boolean(v.buzzer_on)
            }
          : null
      };
    });

    return res.status(200).json({ success: true, vehicles: formatted });
  } catch (error) {
    next(error);
  }
}

// GET /api/vehicles/:id
async function getVehicleById(req, res, next) {
  try {
    const { id } = req.params;
    const vehicle = await store.getVehicle(id);
    if (!vehicle) {
      return res.status(404).json({
        success: false,
        message: `Kendaraan dengan ID ${id} tidak ditemukan`
      });
    }

    const latestPosition = await store.getLatestPosition(id);

    return res.status(200).json({
      success: true,
      vehicle: {
        id: vehicle.id,
        userId: vehicle.user_id,
        name: vehicle.name,
        plate: vehicle.plate,
        isMotor: Boolean(vehicle.is_motor),
        status: store.computeLiveStatus(vehicle),
        createdAt: vehicle.created_at,
        telemetry: store.formatTelemetry(vehicle),
        lastPosition: latestPosition || null
      }
    });
  } catch (error) {
    next(error);
  }
}

// POST /api/vehicles
async function createVehicle(req, res, next) {
  try {
    const userId = req.user ? req.user.id : 1;
    const { name, plate, isMotor, status } = req.body;

    if (!name || !plate) {
      return res.status(400).json({
        success: false,
        message: 'Nama kendaraan dan plat nomor wajib diisi'
      });
    }

    const cleanPlate = plate.trim().toUpperCase();
    const existing = await store.findVehicleByPlate(cleanPlate);
    if (existing) {
      return res.status(409).json({
        success: false,
        message: 'Kendaraan dengan plat nomor tersebut sudah terdaftar'
      });
    }

    const created = await store.createVehicle({
      userId,
      name: name.trim(),
      plate: cleanPlate,
      isMotor: isMotor !== undefined ? Boolean(isMotor) : true,
      status: status ? status.trim() : 'connected'
    });

    return res.status(201).json({
      success: true,
      message: 'Kendaraan berhasil ditambahkan',
      vehicle: {
        id: created.id,
        userId: created.user_id,
        name: created.name,
        plate: created.plate,
        isMotor: Boolean(created.is_motor),
        status: created.status
      }
    });
  } catch (error) {
    next(error);
  }
}

// PUT /api/vehicles/:id
async function updateVehicle(req, res, next) {
  try {
    const { id } = req.params;
    const existing = await store.getVehicle(id);
    if (!existing) {
      return res.status(404).json({
        success: false,
        message: `Kendaraan dengan ID ${id} tidak ditemukan`
      });
    }

    const { name, plate, isMotor } = req.body;
    if (!name || !name.trim() || !plate || !plate.trim()) {
      return res.status(400).json({
        success: false,
        message: 'Nama kendaraan dan plat nomor wajib diisi'
      });
    }

    const cleanPlate = plate.trim().toUpperCase();
    const dup = await store.findVehicleByPlate(cleanPlate);
    if (dup && Number(dup.id) !== Number(id)) {
      return res.status(409).json({
        success: false,
        message: 'Kendaraan dengan plat nomor tersebut sudah terdaftar'
      });
    }

    const updated = await store.updateVehicle(id, {
      name: name.trim(),
      plate: cleanPlate,
      isMotor: isMotor !== undefined ? Boolean(isMotor) : Boolean(existing.is_motor)
    });

    const latestPosition = await store.getLatestPosition(id);

    return res.status(200).json({
      success: true,
      message: 'Kendaraan berhasil diperbarui',
      vehicle: {
        id: updated.id,
        userId: updated.user_id,
        name: updated.name,
        plate: updated.plate,
        isMotor: Boolean(updated.is_motor),
        status: store.computeLiveStatus(updated),
        telemetry: store.formatTelemetry(updated),
        lastPosition: latestPosition || null
      }
    });
  } catch (error) {
    next(error);
  }
}

// DELETE /api/vehicles/:id
async function deleteVehicle(req, res, next) {
  try {
    const { id } = req.params;
    const existing = await store.getVehicle(id);
    if (!existing) {
      return res.status(404).json({
        success: false,
        message: `Kendaraan dengan ID ${id} tidak ditemukan`
      });
    }

    await store.deleteVehicle(id);
    return res.status(200).json({
      success: true,
      message: 'Vehicle deleted successfully'
    });
  } catch (error) {
    next(error);
  }
}

// === KONTROL DARI APLIKASI KE ESP32 ===
async function queueBuzzerOff(req, res, next) {
  try {
    const v = await store.getVehicle(req.params.id);
    const patch = {
      cmd_buzzer_off: true,
      cmd_buzzer_test: false,
      buzzer_on: false,
      theft_alert: false,
      crash_alert: false,
      buzzer_silenced: true
    };
    if (v?.theft_alert) {
      patch.parking_mode = false;
      patch.parking_dist_m = 0;
    }
    store.clearShake(req.params.id);
    await store.applyVehiclePatch(req.params.id, patch);
    return res.json({ success: true, message: 'Perintah MATIKAN BUZZER dikirim ke ESP32' });
  } catch (error) {
    next(error);
  }
}

async function queueFindBike(req, res, next) {
  try {
    await store.applyVehiclePatch(req.params.id, {
      cmd_find_bike: true
    });
    return res.json({ success: true, message: 'Perintah CARI MOTOR (3x beep) dikirim ke ESP32' });
  } catch (error) {
    next(error);
  }
}

async function queueParkingMode(req, res, next) {
  try {
    const enabled = Boolean(req.body?.enabled);
    const patch = {
      cmd_parking_mode: enabled ? 1 : 0,
      parking_mode: enabled
    };
    if (enabled) {
      const latestPos = await store.getLatestPosition(req.params.id);
      if (latestPos && (Number(latestPos.lat) !== 0 || Number(latestPos.lng) !== 0)) {
        patch.park_lat = Number(latestPos.lat);
        patch.park_lng = Number(latestPos.lng);
      }
      patch.parking_dist_m = 0;
      patch.theft_alert = false;
    } else {
      patch.theft_alert = false;
      patch.parking_dist_m = 0;
    }
    await store.applyVehiclePatch(req.params.id, patch);
    return res.json({
      success: true,
      parkingMode: enabled,
      message: enabled
        ? 'Alarm Anti-Geser (Radius 40m) DIAKTIFKAN pada ESP32'
        : 'Alarm Anti-Geser (Radius 40m) DIMATIKAN pada ESP32'
    });
  } catch (error) {
    next(error);
  }
}

async function queueSpeedLimit(req, res, next) {
  try {
    const raw = parseFloat(req.body?.limitKmh);
    if (Number.isNaN(raw) || raw < 10 || raw > 250) {
      return res.status(400).json({
        success: false,
        message: 'Batas kecepatan harus antara 10 sampai 250 km/jam'
      });
    }
    await store.applyVehiclePatch(req.params.id, {
      cmd_speed_limit_kmh: raw,
      speed_limit_kmh: raw
    });
    return res.json({
      success: true,
      speedLimitKmh: raw,
      message: `Speed Limit diubah ke ${raw} km/jam`
    });
  } catch (error) {
    next(error);
  }
}

async function queueBuzzerTest(req, res, next) {
  try {
    await store.applyVehiclePatch(req.params.id, {
      cmd_buzzer_test: true,
      cmd_buzzer_off: false,
      buzzer_on: true,
      buzzer_silenced: false
    });
    return res.json({ success: true, message: 'Perintah TES BUZZER dikirim ke ESP32' });
  } catch (error) {
    next(error);
  }
}

async function queueResetOil(req, res, next) {
  try {
    await store.applyVehiclePatch(req.params.id, {
      cmd_reset_oil: true,
      oil_km: 0,
      oil_alert: false,
      buzzer_on: false,
      buzzer_silenced: false
    });
    return res.json({ success: true, message: 'Perintah RESET SERVIS OLI dikirim ke ESP32' });
  } catch (error) {
    next(error);
  }
}

async function queueResetOdo(req, res, next) {
  try {
    await store.applyVehiclePatch(req.params.id, {
      cmd_reset_odo: true,
      odometer_km: 0,
      oil_km: 0,
      trip_distance_m: 0,
      oil_alert: false,
      buzzer_on: false,
      buzzer_silenced: false
    });
    return res.json({ success: true, message: 'Perintah RESET ODOMETER ke 0 km dikirim ke ESP32' });
  } catch (error) {
    next(error);
  }
}

async function queueResetTrip(req, res, next) {
  try {
    await store.applyVehiclePatch(req.params.id, {
      cmd_reset_trip: true,
      trip_distance_m: 0,
      max_speed_kmh: 0
    });
    return res.json({ success: true, message: 'Perintah RESET TRIP dikirim ke ESP32' });
  } catch (error) {
    next(error);
  }
}

async function queueSimulateOil(req, res, next) {
  try {
    const km = parseFloat(req.body?.km ?? 2000) || 2000;
    const v = await store.getVehicle(req.params.id);
    const curOdo = Number(v?.odometer_km || 0);
    const limitKm = Number(v?.oil_limit_km || 2000);
    await store.applyVehiclePatch(req.params.id, {
      cmd_set_oil_km: km,
      oil_km: km,
      odometer_km: curOdo < km ? km : curOdo,
      oil_alert: km >= limitKm,
      buzzer_on: km >= limitKm,
      buzzer_silenced: false
    });
    return res.json({ success: true, message: `Simulasi ${km} km dikirim ke ESP32` });
  } catch (error) {
    next(error);
  }
}

async function queueShakeSensitivity(req, res, next) {
  try {
    const rawG = parseFloat(req.body?.thresholdG);
    const rawTilt = parseFloat(req.body?.tiltDeg);
    const rawZeroTilt = parseFloat(req.body?.zeroTiltDeg);
    const cfg = store.setShakeConfig(req.params.id, {
      thresholdG: Number.isNaN(rawG) ? undefined : rawG,
      tiltDeg: Number.isNaN(rawTilt) ? undefined : rawTilt,
      zeroTiltDeg: Number.isNaN(rawZeroTilt) ? undefined : rawZeroTilt
    });
    if (
      !Number.isNaN(rawG) ||
      !Number.isNaN(rawTilt) ||
      !Number.isNaN(rawZeroTilt)
    ) {
      store.clearShake(req.params.id);
    }
    return res.json({
      success: true,
      shakeThresholdG: cfg.thresholdG,
      shakeTiltDeg: cfg.tiltDeg,
      zeroTiltDeg: cfg.zeroTiltDeg,
      message: `Sensitivitas guncangan diatur ke ${cfg.thresholdG.toFixed(2)} G / ${cfg.tiltDeg.toFixed(0)}°`
    });
  } catch (error) {
    next(error);
  }
}

async function queueSimulateShake(req, res, next) {
  try {
    const impactG = parseFloat(req.body?.impactG ?? 1.68) || 1.68;
    const tiltDeg = parseFloat(req.body?.tiltDeg ?? 19.5) || 19.5;
    const nowIso = new Date().toISOString();
    store.recordShake(req.params.id, impactG, tiltDeg, nowIso);
    await store.applyVehiclePatch(req.params.id, {
      mpu_ok: true,
      impact_g: impactG,
      tilt_deg: tiltDeg,
      last_telemetry_at: nowIso
    });
    return res.json({
      success: true,
      message: `Simulasi guncangan GPS (${impactG.toFixed(2)} G) diaktifkan`
    });
  } catch (error) {
    next(error);
  }
}

async function queueSimulateMove(req, res, next) {
  try {
    const distM = Math.max(40, parseFloat(req.body?.distanceM ?? 42) || 42);
    const nowIso = new Date().toISOString();
    await store.applyVehiclePatch(req.params.id, {
      parking_mode: true,
      parking_dist_m: distM,
      theft_alert: true,
      buzzer_on: true,
      buzzer_silenced: false,
      cmd_buzzer_test: true,
      cmd_buzzer_off: false,
      last_telemetry_at: nowIso
    });
    return res.json({
      success: true,
      message: `Simulasi motor digeser ${distM.toFixed(0)} meter & alarm aktif`
    });
  } catch (error) {
    next(error);
  }
}

async function clearHistory(req, res, next) {
  try {
    await store.clearHistory(req.params.id);
    return res.json({ success: true, message: 'Riwayat rute kendaraan dibersihkan' });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  getVehicles,
  getVehicleById,
  createVehicle,
  updateVehicle,
  deleteVehicle,
  queueBuzzerOff,
  queueBuzzerTest,
  queueFindBike,
  queueParkingMode,
  queueSpeedLimit,
  queueResetOil,
  queueResetOdo,
  queueResetTrip,
  queueSimulateOil,
  queueShakeSensitivity,
  queueSimulateShake,
  queueSimulateMove,
  clearHistory
};
