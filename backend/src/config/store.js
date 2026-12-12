const fs = require('fs');
const path = require('path');

const IS_VERCEL = Boolean(process.env.VERCEL);
const DATA_FILE = IS_VERCEL
  ? '/tmp/jejakku-demo-db.json'
  : path.join(__dirname, '../../database.json');

const USE_PG = Boolean(process.env.DATABASE_URL);
let pgPool = null;
let initialized = false;

function defaultSeedState() {
  const now = new Date().toISOString();
  return {
    nextUserId: 2,
    nextVehicleId: 3,
    nextPositionId: 4,
    users: [
      {
        id: 1,
        username: 'aryacahyo',
        email: 'arya@jejakku.com',
        password: 'password123',
        name: 'Arya Cahyo',
        created_at: now
      }
    ],
    vehicles: [
      {
        id: 1,
        user_id: 1,
        name: 'Honda Vario 160 (ESP32)',
        plate: 'AB 1234 XY',
        is_motor: true,
        status: 'connected',
        created_at: now,
        speed_kmh: 0,
        max_speed_kmh: 0,
        avg_speed_kmh: 0,
        trip_distance_m: 0,
        odometer_km: 0,
        oil_km: 0,
        oil_limit_km: 2000,
        satellites: 0,
        hdop: 0,
        course_deg: 0,
        altitude_m: 0,
        gps_fix: false,
        moving: false,
        oil_alert: false,
        mpu_ok: false,
        crash_alert: false,
        impact_g: 0,
        tilt_deg: 0,
        buzzer_on: false,
        buzzer_silenced: false,
        last_telemetry_at: null,
        cmd_buzzer_off: false,
        cmd_buzzer_test: false,
        cmd_reset_oil: false,
        cmd_reset_odo: false,
        cmd_reset_trip: false,
        cmd_set_oil_km: null
      },
      {
        id: 2,
        user_id: 1,
        name: 'Toyota Avanza',
        plate: 'AB 5678 CD',
        is_motor: false,
        status: 'connected',
        created_at: now,
        speed_kmh: 0,
        max_speed_kmh: 0,
        avg_speed_kmh: 0,
        trip_distance_m: 0,
        odometer_km: 1420.5,
        oil_km: 1420.5,
        oil_limit_km: 2000,
        satellites: 0,
        hdop: 0,
        course_deg: 0,
        altitude_m: 0,
        gps_fix: false,
        moving: false,
        oil_alert: false,
        mpu_ok: false,
        crash_alert: false,
        impact_g: 0,
        tilt_deg: 0,
        buzzer_on: false,
        buzzer_silenced: false,
        last_telemetry_at: null,
        cmd_buzzer_off: false,
        cmd_buzzer_test: false,
        cmd_reset_oil: false,
        cmd_reset_odo: false,
        cmd_reset_trip: false,
        cmd_set_oil_km: null
      }
    ],
    positions: [
      {
        id: 1,
        vehicle_id: 1,
        lat: -7.743462,
        lng: 110.354662,
        address: 'Yogyakarta (Menunggu sinyal ESP32)',
        speed_kmh: 0,
        odometer_km: 0,
        oil_km: 0,
        satellites: 0,
        hdop: 0,
        course_deg: 0,
        altitude_m: 0,
        timestamp: now
      },
      {
        id: 2,
        vehicle_id: 2,
        lat: -7.7569,
        lng: 110.3784,
        address: 'Jl. Kaliurang KM 5, Sleman, Yogyakarta',
        speed_kmh: 0,
        odometer_km: 1420.5,
        oil_km: 1420.5,
        satellites: 0,
        hdop: 0,
        course_deg: 0,
        altitude_m: 0,
        timestamp: now
      }
    ]
  };
}

let memState = null;

function loadFileState() {
  if (memState) return memState;
  try {
    if (fs.existsSync(DATA_FILE)) {
      memState = JSON.parse(fs.readFileSync(DATA_FILE, 'utf8'));
      return memState;
    }
  } catch (_) {}
  memState = defaultSeedState();
  saveFileState();
  return memState;
}

function saveFileState() {
  try {
    fs.writeFileSync(DATA_FILE, JSON.stringify(memState, null, 2), 'utf8');
  } catch (_) {}
}

let initPromise = null;

async function initStore() {
  if (initialized) return;
  if (initPromise) return initPromise;

  initPromise = (async () => {
    if (USE_PG) {
      const { Pool } = require('pg');
      pgPool = new Pool({
        connectionString: process.env.DATABASE_URL,
        ssl: { rejectUnauthorized: false },
        max: 3,
        idleTimeoutMillis: 15000,
        connectionTimeoutMillis: 5000
      });

      // Cek kolom terbaru tanpa table lock (hindari ALTER TABLE ACCESS EXCLUSIVE LOCK di cold start!)
      const colCheck = await pgPool.query(
        `SELECT 1 FROM information_schema.columns
         WHERE table_schema = 'public' AND table_name = 'vehicles' AND column_name = 'crash_alert'
         LIMIT 1`
      );

      if (colCheck.rowCount === 0) {
        await pgPool.query(`
          CREATE TABLE IF NOT EXISTS users (
            id SERIAL PRIMARY KEY,
            username TEXT UNIQUE NOT NULL,
            email TEXT UNIQUE NOT NULL,
            password TEXT NOT NULL,
            name TEXT,
            created_at TIMESTAMPTZ DEFAULT NOW()
          );
          CREATE TABLE IF NOT EXISTS vehicles (
            id SERIAL PRIMARY KEY,
            user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
            name TEXT NOT NULL,
            plate TEXT UNIQUE NOT NULL,
            is_motor BOOLEAN DEFAULT TRUE,
            status TEXT DEFAULT 'connected',
            created_at TIMESTAMPTZ DEFAULT NOW(),
            speed_kmh DOUBLE PRECISION DEFAULT 0,
            max_speed_kmh DOUBLE PRECISION DEFAULT 0,
            avg_speed_kmh DOUBLE PRECISION DEFAULT 0,
            trip_distance_m DOUBLE PRECISION DEFAULT 0,
            odometer_km DOUBLE PRECISION DEFAULT 0,
            oil_km DOUBLE PRECISION DEFAULT 0,
            oil_limit_km DOUBLE PRECISION DEFAULT 2000,
            satellites INTEGER DEFAULT 0,
            hdop DOUBLE PRECISION DEFAULT 0,
            course_deg DOUBLE PRECISION DEFAULT 0,
            altitude_m DOUBLE PRECISION DEFAULT 0,
            gps_fix BOOLEAN DEFAULT FALSE,
            moving BOOLEAN DEFAULT FALSE,
            oil_alert BOOLEAN DEFAULT FALSE,
            buzzer_on BOOLEAN DEFAULT FALSE,
            buzzer_silenced BOOLEAN DEFAULT FALSE,
            last_telemetry_at TIMESTAMPTZ,
            cmd_buzzer_off BOOLEAN DEFAULT FALSE,
            cmd_buzzer_test BOOLEAN DEFAULT FALSE,
            cmd_reset_oil BOOLEAN DEFAULT FALSE,
            cmd_reset_odo BOOLEAN DEFAULT FALSE,
            cmd_reset_trip BOOLEAN DEFAULT FALSE,
            cmd_set_oil_km DOUBLE PRECISION
          );
          ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS overspeed BOOLEAN DEFAULT FALSE;
          ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS speed_limit_kmh DOUBLE PRECISION DEFAULT 110;
          ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS parking_mode BOOLEAN DEFAULT FALSE;
          ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS park_lat DOUBLE PRECISION DEFAULT 0;
          ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS park_lng DOUBLE PRECISION DEFAULT 0;
          ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS parking_dist_m DOUBLE PRECISION DEFAULT 0;
          ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS theft_alert BOOLEAN DEFAULT FALSE;
          ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS cmd_find_bike BOOLEAN DEFAULT FALSE;
          ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS cmd_parking_mode INTEGER;
          ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS cmd_speed_limit_kmh DOUBLE PRECISION;
          ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS mpu_ok BOOLEAN DEFAULT FALSE;
          ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS crash_alert BOOLEAN DEFAULT FALSE;
          ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS impact_g DOUBLE PRECISION DEFAULT 0;
          ALTER TABLE vehicles ADD COLUMN IF NOT EXISTS tilt_deg DOUBLE PRECISION DEFAULT 0;
          CREATE TABLE IF NOT EXISTS positions (
            id SERIAL PRIMARY KEY,
            vehicle_id INTEGER NOT NULL REFERENCES vehicles(id) ON DELETE CASCADE,
            lat DOUBLE PRECISION NOT NULL,
            lng DOUBLE PRECISION NOT NULL,
            address TEXT,
            speed_kmh DOUBLE PRECISION DEFAULT 0,
            odometer_km DOUBLE PRECISION DEFAULT 0,
            oil_km DOUBLE PRECISION DEFAULT 0,
            satellites INTEGER DEFAULT 0,
            hdop DOUBLE PRECISION DEFAULT 0,
            course_deg DOUBLE PRECISION DEFAULT 0,
            altitude_m DOUBLE PRECISION DEFAULT 0,
            timestamp TIMESTAMPTZ DEFAULT NOW()
          );
        `);

        const { rows } = await pgPool.query('SELECT COUNT(*)::int AS cnt FROM users');
        if (rows[0].cnt === 0) {
          const u = await pgPool.query(
            `INSERT INTO users (username, email, password, name) VALUES ($1,$2,$3,$4) RETURNING id`,
            ['aryacahyo', 'arya@jejakku.com', 'password123', 'Arya Cahyo']
          );
          const uid = u.rows[0].id;
          const v1 = await pgPool.query(
            `INSERT INTO vehicles (user_id, name, plate, is_motor, status, odometer_km, oil_km, oil_limit_km)
             VALUES ($1,$2,$3,$4,$5,$6,$7,$8) RETURNING id`,
            [uid, 'Honda Vario 160 (ESP32)', 'AB 1234 XY', true, 'connected', 0, 0, 2000]
          );
          await pgPool.query(
            `INSERT INTO positions (vehicle_id, lat, lng, address) VALUES ($1,$2,$3,$4)`,
            [v1.rows[0].id, -7.743462, 110.354662, 'Yogyakarta (Menunggu sinyal ESP32)']
          );
        }
      }
    } else {
      loadFileState();
    }
    initialized = true;
  })().catch((err) => {
    initPromise = null;
    throw err;
  });

  return initPromise;
}

function computeLiveStatus(v) {
  if (!v.last_telemetry_at) return 'disconnected';
  const ageMs = Date.now() - new Date(v.last_telemetry_at).getTime();
  if (Number.isNaN(ageMs) || ageMs > 15000) return 'disconnected';
  return v.gps_fix ? 'connected' : 'searching';
}

function formatTelemetry(v) {
  const liveStatus = computeLiveStatus(v);
  const isOnline = liveStatus !== 'disconnected';
  return {
    speedKmh: isOnline ? Number(v.speed_kmh || 0) : 0,
    maxSpeedKmh: Number(v.max_speed_kmh || 0),
    avgSpeedKmh: Number(v.avg_speed_kmh || 0),
    tripDistanceM: Number(v.trip_distance_m || 0),
    odometerKm: Number(v.odometer_km || 0),
    oilKm: Number(v.oil_km || 0),
    oilLimitKm: Number(v.oil_limit_km || 2000),
    satellites: isOnline ? Number(v.satellites || 0) : 0,
    hdop: isOnline ? Number(v.hdop || 0) : 0,
    courseDeg: Number(v.course_deg || 0),
    altitudeM: Number(v.altitude_m || 0),
    gpsFix: liveStatus === 'connected',
    isOnline,
    liveStatus,
    moving: isOnline && Boolean(v.moving),
    oilAlert: Boolean(v.oil_alert),
    overspeed: isOnline && Boolean(v.overspeed),
    speedLimitKmh: Number(v.speed_limit_kmh || 110),
    parkingMode: Boolean(v.parking_mode),
    parkLat: Number(v.park_lat || 0),
    parkLng: Number(v.park_lng || 0),
    parkingDistM: Number(v.parking_dist_m || 0),
    theftAlert: Boolean(v.theft_alert),
    mpuOk: isOnline && Boolean(v.mpu_ok),
    crashAlert: Boolean(v.crash_alert),
    impactG: Number(v.impact_g || 0),
    tiltDeg: Number(v.tilt_deg || 0),
    buzzerOn: isOnline && Boolean(v.buzzer_on),
    buzzerSilenced: Boolean(v.buzzer_silenced),
    lastTelemetryAt: v.last_telemetry_at ? new Date(v.last_telemetry_at).toISOString() : null
  };
}

const store = {
  initStore,
  computeLiveStatus,
  formatTelemetry,
  mode: USE_PG ? 'postgresql' : (IS_VERCEL ? 'vercel-tmp-json' : 'local-json'),

  async findUserByLogin(identifier) {
    await initStore();
    const idf = identifier.trim().toLowerCase();
    if (USE_PG) {
      const r = await pgPool.query(
        'SELECT * FROM users WHERE LOWER(username)=$1 OR LOWER(email)=$1 LIMIT 1',
        [idf]
      );
      return r.rows[0] || null;
    }
    const s = loadFileState();
    return s.users.find(
      (u) => u.username.toLowerCase() === idf || u.email.toLowerCase() === idf
    ) || null;
  },

  async findUserConflict(username, email) {
    await initStore();
    if (USE_PG) {
      const r = await pgPool.query(
        'SELECT * FROM users WHERE username=$1 OR email=$2 LIMIT 1',
        [username, email]
      );
      return r.rows[0] || null;
    }
    const s = loadFileState();
    return s.users.find((u) => u.username === username || u.email === email) || null;
  },

  async createUser({ username, email, password, name }) {
    await initStore();
    if (USE_PG) {
      const r = await pgPool.query(
        'INSERT INTO users (username, email, password, name) VALUES ($1,$2,$3,$4) RETURNING *',
        [username, email, password, name]
      );
      return r.rows[0];
    }
    const s = loadFileState();
    const user = {
      id: s.nextUserId++,
      username,
      email,
      password,
      name,
      created_at: new Date().toISOString()
    };
    s.users.push(user);
    saveFileState();
    return user;
  },

  async listVehicles(userId) {
    await initStore();
    if (USE_PG) {
      const vRes = await pgPool.query(
        'SELECT * FROM vehicles WHERE user_id=$1 ORDER BY id ASC',
        [userId]
      );
      const out = [];
      for (const v of vRes.rows) {
        const pRes = await pgPool.query(
          'SELECT * FROM positions WHERE vehicle_id=$1 ORDER BY id DESC LIMIT 1',
          [v.id]
        );
        const p = pRes.rows[0] || null;
        out.push({ vehicle: v, lastPosition: p });
      }
      return out;
    }
    const s = loadFileState();
    return s.vehicles
      .filter((v) => Number(v.user_id) === Number(userId))
      .map((v) => {
        const vehPos = s.positions.filter((p) => Number(p.vehicle_id) === Number(v.id));
        return { vehicle: v, lastPosition: vehPos.length ? vehPos[vehPos.length - 1] : null };
      });
  },

  async getVehicle(id) {
    await initStore();
    const vid = Number(id);
    if (USE_PG) {
      const r = await pgPool.query('SELECT * FROM vehicles WHERE id=$1', [vid]);
      return r.rows[0] || null;
    }
    const s = loadFileState();
    return s.vehicles.find((v) => Number(v.id) === vid) || null;
  },

  async findVehicleByPlate(plate) {
    await initStore();
    if (USE_PG) {
      const r = await pgPool.query('SELECT * FROM vehicles WHERE plate=$1', [plate]);
      return r.rows[0] || null;
    }
    const s = loadFileState();
    return s.vehicles.find((v) => v.plate === plate) || null;
  },

  async createVehicle({ userId, name, plate, isMotor, status }) {
    await initStore();
    if (USE_PG) {
      const r = await pgPool.query(
        'INSERT INTO vehicles (user_id, name, plate, is_motor, status) VALUES ($1,$2,$3,$4,$5) RETURNING *',
        [userId, name, plate, Boolean(isMotor), status]
      );
      return r.rows[0];
    }
    const s = loadFileState();
    const v = {
      id: s.nextVehicleId++,
      user_id: userId,
      name,
      plate,
      is_motor: Boolean(isMotor),
      status,
      created_at: new Date().toISOString(),
      speed_kmh: 0,
      max_speed_kmh: 0,
      avg_speed_kmh: 0,
      trip_distance_m: 0,
      odometer_km: 0,
      oil_km: 0,
      oil_limit_km: 2000,
      satellites: 0,
      hdop: 0,
      course_deg: 0,
      altitude_m: 0,
      gps_fix: false,
      moving: false,
      oil_alert: false,
      mpu_ok: false,
      crash_alert: false,
      impact_g: 0,
      tilt_deg: 0,
      buzzer_on: false,
      buzzer_silenced: false,
      last_telemetry_at: null,
      cmd_buzzer_off: false,
      cmd_buzzer_test: false,
      cmd_reset_oil: false,
      cmd_reset_odo: false,
      cmd_reset_trip: false,
      cmd_set_oil_km: null
    };
    s.vehicles.push(v);
    saveFileState();
    return v;
  },

  async deleteVehicle(id) {
    await initStore();
    const vid = Number(id);
    if (USE_PG) {
      await pgPool.query('DELETE FROM positions WHERE vehicle_id=$1', [vid]);
      await pgPool.query('DELETE FROM vehicles WHERE id=$1', [vid]);
      return;
    }
    const s = loadFileState();
    s.positions = s.positions.filter((p) => Number(p.vehicle_id) !== vid);
    s.vehicles = s.vehicles.filter((v) => Number(v.id) !== vid);
    saveFileState();
  },

  async updateTelemetryAndPopCommands(vehicleId, data) {
    await initStore();
    const vid = Number(vehicleId);
    const vehicle = await this.getVehicle(vid);
    if (!vehicle) return null;

    const commands = {
      buzzerOff: Boolean(vehicle.cmd_buzzer_off),
      buzzerTest: Boolean(vehicle.cmd_buzzer_test),
      findBike: Boolean(vehicle.cmd_find_bike),
      parkingMode:
        vehicle.cmd_parking_mode === 1
          ? true
          : vehicle.cmd_parking_mode === 0
            ? false
            : null,
      resetOil: Boolean(vehicle.cmd_reset_oil),
      resetOdo: Boolean(vehicle.cmd_reset_odo),
      resetTrip: Boolean(vehicle.cmd_reset_trip),
      setOilKm:
        vehicle.cmd_set_oil_km !== null && vehicle.cmd_set_oil_km !== undefined
          ? Number(vehicle.cmd_set_oil_km)
          : null,
      setSpeedLimit:
        vehicle.cmd_speed_limit_kmh !== null && vehicle.cmd_speed_limit_kmh !== undefined
          ? Number(vehicle.cmd_speed_limit_kmh)
          : null
    };

    const buffered = Array.isArray(data.bufferedPoints) ? data.bufferedPoints : [];

    // Jangan timpa state di DB dengan data lama ESP32 tepat saat perintah baru sedang dikirim balik (cegah tombol berkedip!)
    const effectiveParkingMode =
      commands.parkingMode !== null ? commands.parkingMode : data.parkingMode;
    const effectiveSpeedLimit =
      commands.setSpeedLimit !== null ? commands.setSpeedLimit : data.speedLimitKmh;
    const effectiveBuzzerOn = commands.buzzerOff ? false : data.isBuzzerOn;
    const effectiveTheftAlert =
      commands.buzzerOff || commands.parkingMode === false ? false : data.theftAlert;
    const effectiveCrashAlert = commands.buzzerOff ? false : data.crashAlert;

    if (USE_PG) {
      await pgPool.query(
        `UPDATE vehicles SET
           status='connected', speed_kmh=$1, max_speed_kmh=$2, avg_speed_kmh=$3,
           trip_distance_m=$4, odometer_km=$5, oil_km=$6, oil_limit_km=$7,
           satellites=$8, hdop=$9, course_deg=$10, altitude_m=$11,
           gps_fix=$12, moving=$13, oil_alert=$14, buzzer_on=$15, buzzer_silenced=$16,
           overspeed=$17, speed_limit_kmh=$18, parking_mode=$19,
           park_lat=$20, park_lng=$21, parking_dist_m=$22, theft_alert=$23,
           mpu_ok=$24, crash_alert=$25, impact_g=$26, tilt_deg=$27,
           last_telemetry_at=$28,
           cmd_buzzer_off=FALSE, cmd_buzzer_test=FALSE, cmd_find_bike=FALSE,
           cmd_parking_mode=NULL, cmd_reset_oil=FALSE, cmd_reset_odo=FALSE,
           cmd_reset_trip=FALSE, cmd_set_oil_km=NULL, cmd_speed_limit_kmh=NULL
         WHERE id=$29`,
        [
          data.speedKmh, data.maxSpeedKmh, data.avgSpeedKmh,
          data.tripDistanceM, data.odometerKm, data.oilKm, data.oilLimitKm,
          data.satellites, data.hdop, data.courseDeg, data.altitudeM,
          data.isFix, data.isMoving, data.isOilAlert, effectiveBuzzerOn, data.isBuzzerSilenced,
          data.isOverspeed, effectiveSpeedLimit, effectiveParkingMode,
          data.parkLat, data.parkLng, data.parkingDistM, effectiveTheftAlert,
          data.mpuOk, effectiveCrashAlert, data.impactG, data.tiltDeg,
          data.timestamp, vid
        ]
      );

      for (const pt of buffered) {
        const bLat = parseFloat(pt.lat);
        const bLng = parseFloat(pt.lng);
        if (!Number.isNaN(bLat) && !Number.isNaN(bLng) && (bLat !== 0 || bLng !== 0)) {
          await pgPool.query(
            `INSERT INTO positions (vehicle_id, lat, lng, address, timestamp, speed_kmh, odometer_km, oil_km, satellites)
             VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)`,
            [
              vid, bLat, bLng,
              `Buffer Offline | Odo: ${Number(pt.odometerKm || 0).toFixed(2)} km`,
              data.timestamp,
              Number(pt.speedKmh || 0),
              Number(pt.odometerKm || 0),
              Number(pt.oilKm || 0),
              Number(pt.satellites || 0)
            ]
          );
        }
      }

      let inserted = null;
      if (data.isFix) {
        const pr = await pgPool.query(
          `INSERT INTO positions (vehicle_id, lat, lng, address, timestamp, speed_kmh, odometer_km, oil_km, satellites, hdop, course_deg, altitude_m)
           VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12) RETURNING id`,
          [
            vid, data.lat, data.lng, data.address, data.timestamp,
            data.speedKmh, data.odometerKm, data.oilKm, data.satellites,
            data.hdop, data.courseDeg, data.altitudeM
          ]
        );
        inserted = {
          id: pr.rows[0].id,
          vehicleId: vid,
          lat: data.lat,
          lng: data.lng,
          address: data.address,
          speedKmh: data.speedKmh,
          odometerKm: data.odometerKm,
          oilKm: data.oilKm,
          satellites: data.satellites,
          timestamp: data.timestamp
        };
      }
      return { position: inserted, commands };
    }

    const s = loadFileState();
    const v = s.vehicles.find((x) => Number(x.id) === vid);
    Object.assign(v, {
      status: 'connected',
      speed_kmh: data.speedKmh,
      max_speed_kmh: data.maxSpeedKmh,
      avg_speed_kmh: data.avgSpeedKmh,
      trip_distance_m: data.tripDistanceM,
      odometer_km: data.odometerKm,
      oil_km: data.oilKm,
      oil_limit_km: data.oilLimitKm,
      satellites: data.satellites,
      hdop: data.hdop,
      course_deg: data.courseDeg,
      altitude_m: data.altitudeM,
      gps_fix: data.isFix,
      moving: data.isMoving,
      oil_alert: data.isOilAlert,
      overspeed: data.isOverspeed,
      speed_limit_kmh: effectiveSpeedLimit,
      parking_mode: effectiveParkingMode,
      park_lat: data.parkLat,
      park_lng: data.parkLng,
      parking_dist_m: data.parkingDistM,
      theft_alert: effectiveTheftAlert,
      mpu_ok: data.mpuOk,
      crash_alert: effectiveCrashAlert,
      impact_g: data.impactG,
      tilt_deg: data.tiltDeg,
      buzzer_on: effectiveBuzzerOn,
      buzzer_silenced: data.isBuzzerSilenced,
      last_telemetry_at: data.timestamp,
      cmd_buzzer_off: false,
      cmd_buzzer_test: false,
      cmd_find_bike: false,
      cmd_parking_mode: null,
      cmd_reset_oil: false,
      cmd_reset_odo: false,
      cmd_reset_trip: false,
      cmd_set_oil_km: null,
      cmd_speed_limit_kmh: null
    });

    for (const pt of buffered) {
      const bLat = parseFloat(pt.lat);
      const bLng = parseFloat(pt.lng);
      if (!Number.isNaN(bLat) && !Number.isNaN(bLng) && (bLat !== 0 || bLng !== 0)) {
        s.positions.push({
          id: s.nextPositionId++,
          vehicle_id: vid,
          lat: bLat,
          lng: bLng,
          address: `Buffer Offline | Odo: ${Number(pt.odometerKm || 0).toFixed(2)} km`,
          speed_kmh: Number(pt.speedKmh || 0),
          odometer_km: Number(pt.odometerKm || 0),
          oil_km: Number(pt.oilKm || 0),
          satellites: Number(pt.satellites || 0),
          hdop: 0,
          course_deg: 0,
          altitude_m: 0,
          timestamp: data.timestamp
        });
      }
    }

    let inserted = null;
    if (data.isFix) {
      const pos = {
        id: s.nextPositionId++,
        vehicle_id: vid,
        lat: data.lat,
        lng: data.lng,
        address: data.address,
        speed_kmh: data.speedKmh,
        odometer_km: data.odometerKm,
        oil_km: data.oilKm,
        satellites: data.satellites,
        hdop: data.hdop,
        course_deg: data.courseDeg,
        altitude_m: data.altitudeM,
        timestamp: data.timestamp
      };
      s.positions.push(pos);
      if (s.positions.length > 1000) {
        s.positions = s.positions.slice(-1000);
      }
      inserted = {
        id: pos.id,
        vehicleId: vid,
        lat: pos.lat,
        lng: pos.lng,
        address: pos.address,
        speedKmh: pos.speed_kmh,
        odometerKm: pos.odometer_km,
        oilKm: pos.oil_km,
        satellites: pos.satellites,
        timestamp: pos.timestamp
      };
    }

    saveFileState();
    return { position: inserted, commands };
  },

  async getLatestPosition(vehicleId) {
    await initStore();
    const vid = Number(vehicleId);
    if (USE_PG) {
      const r = await pgPool.query(
        'SELECT * FROM positions WHERE vehicle_id=$1 ORDER BY id DESC LIMIT 1',
        [vid]
      );
      return r.rows[0] || null;
    }
    const s = loadFileState();
    const list = s.positions.filter((p) => Number(p.vehicle_id) === vid);
    return list.length ? list[list.length - 1] : null;
  },

  async getPositionHistory(vehicleId, limit = 200) {
    await initStore();
    const vid = Number(vehicleId);
    if (USE_PG) {
      const r = await pgPool.query(
        `SELECT * FROM (
           SELECT * FROM positions WHERE vehicle_id=$1 ORDER BY id DESC LIMIT $2
         ) sub ORDER BY id ASC`,
        [vid, limit]
      );
      return r.rows;
    }
    const s = loadFileState();
    const list = s.positions.filter((p) => Number(p.vehicle_id) === vid);
    return list.slice(-limit);
  },

  async applyVehiclePatch(vehicleId, patch) {
    await initStore();
    const vid = Number(vehicleId);
    if (USE_PG) {
      const keys = Object.keys(patch);
      const sets = keys.map((k, idx) => `${k}=$${idx + 1}`).join(', ');
      const vals = keys.map((k) => patch[k]);
      vals.push(vid);
      await pgPool.query(`UPDATE vehicles SET ${sets} WHERE id=$${vals.length}`, vals);
      return;
    }
    const s = loadFileState();
    const v = s.vehicles.find((x) => Number(x.id) === vid);
    if (v) {
      Object.assign(v, patch);
      saveFileState();
    }
  },

  async clearHistory(vehicleId) {
    await initStore();
    const vid = Number(vehicleId);
    if (USE_PG) {
      await pgPool.query('DELETE FROM positions WHERE vehicle_id=$1', [vid]);
      return;
    }
    const s = loadFileState();
    s.positions = s.positions.filter((p) => Number(p.vehicle_id) !== vid);
    saveFileState();
  }
};

module.exports = store;
