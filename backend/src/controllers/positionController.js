const store = require('../config/store');

// POST /api/positions
async function updatePosition(req, res, next) {
  try {
    const {
      vehicleId,
      lat,
      lng,
      address,
      timestamp,
      speedKmh,
      speed,
      maxSpeedKmh,
      avgSpeedKmh,
      tripDistanceM,
      odometerKm,
      oilKm,
      oilLimitKm,
      satellites,
      hdop,
      courseDeg,
      altitudeM,
      fix,
      moving,
      oilAlert,
      overspeed,
      speedLimitKmh,
      parkingMode,
      parkLat,
      parkLng,
      parkingDistM,
      theftAlert,
      mpuOk,
      crashAlert,
      shakeAlert,
      vibrationAlert,
      guncangan,
      impactG,
      tiltDeg,
      buzzerOn,
      buzzerSilenced,
      bufferedPoints
    } = req.body;

    if (!vehicleId) {
      return res.status(400).json({
        success: false,
        message: 'vehicleId wajib diisi'
      });
    }

    const posTimestamp = timestamp || new Date().toISOString();
    const numSpeed = parseFloat(speedKmh ?? speed ?? 0) || 0;
    const numMaxSpeed = parseFloat(maxSpeedKmh ?? 0) || 0;
    const numAvgSpeed = parseFloat(avgSpeedKmh ?? 0) || 0;
    const numTripM = parseFloat(tripDistanceM ?? 0) || 0;
    const numOdoKm = parseFloat(odometerKm ?? 0) || 0;
    const numOilKm = parseFloat(oilKm ?? 0) || 0;
    const numOilLimit = parseFloat(oilLimitKm ?? 2000) || 2000;
    const numSats = parseInt(satellites ?? 0, 10) || 0;
    const numHdop = parseFloat(hdop ?? 0) || 0;
    const numCourse = parseFloat(courseDeg ?? 0) || 0;
    const numAlt = parseFloat(altitudeM ?? 0) || 0;

    const parsedLat = parseFloat(lat);
    const parsedLng = parseFloat(lng);
    const hasValidCoord =
      lat !== undefined &&
      lng !== undefined &&
      !Number.isNaN(parsedLat) &&
      !Number.isNaN(parsedLng) &&
      (parsedLat !== 0 || parsedLng !== 0);

    const isFix = fix !== undefined ? Boolean(fix) && hasValidCoord : hasValidCoord;
    const isMoving = moving !== undefined ? Boolean(moving) : numSpeed >= 1.5;
    const isOilAlert = oilAlert !== undefined ? Boolean(oilAlert) : numOilKm >= numOilLimit;
    const numSpeedLimit = parseFloat(speedLimitKmh ?? 110) || 110;
    const isOverspeed = overspeed !== undefined ? Boolean(overspeed) : (isFix && numSpeed >= numSpeedLimit);

    const posAddress =
      address ||
      `Kecepatan: ${numSpeed.toFixed(1)} km/jam | Odo: ${numOdoKm.toFixed(2)} km | Sat: ${numSats}`;

    const result = await store.updateTelemetryAndPopCommands(vehicleId, {
      lat: hasValidCoord ? parsedLat : 0,
      lng: hasValidCoord ? parsedLng : 0,
      address: posAddress,
      timestamp: posTimestamp,
      speedKmh: numSpeed,
      maxSpeedKmh: numMaxSpeed,
      avgSpeedKmh: numAvgSpeed,
      tripDistanceM: numTripM,
      odometerKm: numOdoKm,
      oilKm: numOilKm,
      oilLimitKm: numOilLimit,
      satellites: numSats,
      hdop: numHdop,
      courseDeg: numCourse,
      altitudeM: numAlt,
      hasValidCoord,
      isFix,
      isMoving,
      isOilAlert,
      isOverspeed,
      speedLimitKmh: numSpeedLimit,
      parkingMode: Boolean(parkingMode),
      parkLat: parseFloat(parkLat ?? 0) || 0,
      parkLng: parseFloat(parkLng ?? 0) || 0,
      parkingDistM: parseFloat(parkingDistM ?? 0) || 0,
      theftAlert: Boolean(theftAlert),
      mpuOk: Boolean(mpuOk),
      crashAlert: Boolean(crashAlert),
      shakeAlert: Boolean(shakeAlert || vibrationAlert || guncangan),
      impactG: parseFloat(impactG ?? 0) || 0,
      tiltDeg: parseFloat(tiltDeg ?? 0) || 0,
      isBuzzerOn: Boolean(buzzerOn),
      isBuzzerSilenced: Boolean(buzzerSilenced),
      bufferedPoints: Array.isArray(bufferedPoints) ? bufferedPoints : []
    });

    if (!result) {
      return res.status(404).json({
        success: false,
        message: `Kendaraan dengan ID ${vehicleId} tidak ditemukan`
      });
    }

    return res.status(201).json({
      success: true,
      message: isFix ? 'Position & telemetry updated' : 'Telemetry updated (waiting GPS fix)',
      position: result.position,
      commands: result.commands
    });
  } catch (error) {
    next(error);
  }
}

// GET /api/positions/:vehicleId
async function getLatestPosition(req, res, next) {
  try {
    const { vehicleId } = req.params;
    const vehicle = await store.getVehicle(vehicleId);
    if (!vehicle) {
      return res.status(404).json({
        success: false,
        message: `Kendaraan dengan ID ${vehicleId} tidak ditemukan`
      });
    }

    const position = await store.getLatestPosition(vehicleId);
    return res.status(200).json({
      success: true,
      position: position
        ? {
            id: position.id,
            vehicleId: position.vehicle_id,
            lat: Number(position.lat),
            lng: Number(position.lng),
            address: position.address || '',
            speedKmh: Number(position.speed_kmh || 0),
            odometerKm: Number(position.odometer_km || 0),
            oilKm: Number(position.oil_km || 0),
            satellites: Number(position.satellites || 0),
            timestamp: position.timestamp
          }
        : null,
      telemetry: store.formatTelemetry(vehicle)
    });
  } catch (error) {
    next(error);
  }
}

// GET /api/positions/:vehicleId/history
async function getPositionHistory(req, res, next) {
  try {
    const { vehicleId } = req.params;
    const limit = parseInt(req.query.limit, 10) || 200;

    const vehicle = await store.getVehicle(vehicleId);
    if (!vehicle) {
      return res.status(404).json({
        success: false,
        message: `Kendaraan dengan ID ${vehicleId} tidak ditemukan`
      });
    }

    const history = await store.getPositionHistory(vehicleId, limit);
    const latestPos = history.length > 0
      ? history[history.length - 1]
      : await store.getLatestPosition(vehicleId);

    const formattedHistory = history.map((pos) => ({
      id: pos.id,
      vehicleId: pos.vehicle_id,
      lat: Number(pos.lat),
      lng: Number(pos.lng),
      address: pos.address || '',
      speedKmh: Number(pos.speed_kmh || 0),
      odometerKm: Number(pos.odometer_km || 0),
      oilKm: Number(pos.oil_km || 0),
      satellites: Number(pos.satellites || 0),
      timestamp: pos.timestamp
    }));

    if (formattedHistory.length === 0 && latestPos) {
      formattedHistory.push({
        id: latestPos.id,
        vehicleId: latestPos.vehicle_id,
        lat: Number(latestPos.lat),
        lng: Number(latestPos.lng),
        address: latestPos.address || '',
        speedKmh: Number(latestPos.speed_kmh || 0),
        odometerKm: Number(latestPos.odometer_km || 0),
        oilKm: Number(latestPos.oil_km || 0),
        satellites: Number(latestPos.satellites || 0),
        timestamp: latestPos.timestamp
      });
    }

    return res.status(200).json({
      success: true,
      vehicle: { id: vehicle.id, name: vehicle.name },
      telemetry: store.formatTelemetry(vehicle),
      lastPosition: formattedHistory.length > 0
        ? formattedHistory[formattedHistory.length - 1]
        : null,
      count: formattedHistory.length,
      history: formattedHistory
    });
  } catch (error) {
    next(error);
  }
}

module.exports = {
  updatePosition,
  getLatestPosition,
  getPositionHistory
};
