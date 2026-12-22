const express = require('express');
const cors = require('cors');
const morgan = require('morgan');
const dotenv = require('dotenv');
const path = require('path');
const os = require('os');
const store = require('./config/store');
const requestLogger = require('./middleware/logger');

dotenv.config();

const app = express();
const PORT = process.env.PORT || 3000;

app.set('etag', false);

app.use(cors({
  origin: '*',
  methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization', 'Cache-Control', 'Pragma']
}));

// Matikan caching pada seluruh endpoint API agar posisi GPS di peta selalu live real-time
app.use('/api', (req, res, next) => {
  res.set('Cache-Control', 'no-store, no-cache, must-revalidate, proxy-revalidate');
  res.set('Pragma', 'no-cache');
  res.set('Expires', '0');
  res.set('Surrogate-Control', 'no-store');
  next();
});

app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use(morgan('dev'));
app.use(requestLogger);

// Pastikan store siap pada setiap request (penting untuk Vercel serverless)
app.use(async (req, res, next) => {
  try {
    await store.initStore();
    next();
  } catch (err) {
    next(err);
  }
});

// Serve JEJAKKU (DEMO) Mobile & Desktop Web App + Logo
const publicDir = path.join(__dirname, '../public');
app.use('/demo', express.static(publicDir));

const authRoutes = require('./routes/auth');
const vehicleRoutes = require('./routes/vehicles');
const positionRoutes = require('./routes/positions');

app.get('/', (req, res) => {
  res.redirect('/demo/');
});

app.get('/api/health', (req, res) => {
  res.json({
    status: 'ok',
    app: 'JEJAKKU (DEMO)',
    storage: store.mode,
    uptime: process.uptime(),
    timestamp: new Date().toISOString()
  });
});

app.use('/api/auth', authRoutes);
app.use('/api/vehicles', vehicleRoutes);
app.use('/api/positions', positionRoutes);

app.use((req, res) => {
  res.status(404).json({
    success: false,
    message: `Endpoint ${req.method} ${req.originalUrl} tidak ditemukan`
  });
});

app.use((err, req, res, next) => {
  console.error('Server Error:', err);
  const status = err.status || 500;
  res.status(status).json({
    success: false,
    message: err.message || 'Terjadi kesalahan pada server internal'
  });
});

function getLanIps() {
  const ips = [];
  const nets = os.networkInterfaces();
  for (const name of Object.keys(nets)) {
    for (const net of nets[name] || []) {
      if (net.family === 'IPv4' && !net.internal) ips.push(net.address);
    }
  }
  return ips;
}

// Jalankan server lokal hanya jika bukan di Vercel serverless
if (!process.env.VERCEL && require.main === module) {
  store.initStore().then(() => {
    app.listen(PORT, '0.0.0.0', () => {
      const lanIps = getLanIps();
      console.log('====================================================');
      console.log(` JEJAKKU (DEMO) Backend running on port ${PORT} (${store.mode})`);
      console.log(` Laptop URL : http://localhost:${PORT}/demo/`);
      lanIps.forEach((ip) => {
        console.log(` WiFi/HP URL: http://${ip}:${PORT}/demo/`);
        console.log(` ESP32 POST : http://${ip}:${PORT}/api/positions`);
      });
      console.log('====================================================');
    });
  }).catch((error) => {
    console.error('Gagal menjalankan server:', error);
    process.exit(1);
  });
}

module.exports = app;
