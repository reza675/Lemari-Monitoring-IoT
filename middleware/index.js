
const mqtt = require('mqtt');
const express = require('express');
const http = require('http');
const path = require('path');
const { WebSocketServer } = require('ws');

require('dotenv').config(); 
const { Pool } = require('pg'); 

const MQTT_BROKER = 'mqtt://broker.emqx.io';
const MQTT_TOPIC_SENSOR = 'lemari/sensor';
const MQTT_CLIENT_ID = 'Middleware_Server_01'; 
const app = express();
const PORT = 3000;

// Middleware untuk parsing JSON body dari request
app.use(express.json());

// CORS untuk mobile app
app.use((req, res, next) => {
  res.header('Access-Control-Allow-Origin', '*');
  res.header('Access-Control-Allow-Methods', 'GET, POST, PUT, DELETE');
  res.header('Access-Control-Allow-Headers', 'Content-Type');
  next();
});

let dataSensorTerakhir = {
  suhu: 0,
  pintu: "tertutup",
  buzzer: "OFF",
  waktu: new Date().toISOString()
};

// Database Connection
const pool = new Pool({
  connectionString: process.env.DATABASE_URL,
  ssl: {
    rejectUnauthorized: false
  }
});

console.log("[DB] Mencoba terhubung ke Neon (PostgreSQL)...");
pool.query('SELECT NOW()', (err, res) => {
  if (err) {
    console.error("[DB] ERROR: Gagal terhubung ke database.", err);
  } else {
    console.log(`[DB] OK: Berhasil terhubung ke database. Waktu server DB: ${res.rows[0].now}`);
  }
});

const server = http.createServer(app);
const wss = new WebSocketServer({ server });
console.log("[OK] Server WebSocket (WSS) sedang berjalan.");

// WebSocket Logic
wss.on('connection', (ws) => {
  console.log('[INFO] Browser terhubung ke WebSocket.');
  ws.send(JSON.stringify(dataSensorTerakhir));
  ws.on('close', () => { console.log('[INFO] Browser terputus.'); });

  ws.on('message', (message) => {
    try {
      const data = JSON.parse(message);
      console.log('[PERINTAH DARI BROWSER]', data);
      
      if (data.perintah === 'TUTUP_SERVO') {
        client.publish('lemari/perintah/servo', 'TUTUP');
        console.log('-> (MQTT) Mengirim TUTUP ke ESP32');
      }
    } catch (e) {
      console.error('Bukan JSON dari browser:', e);
    }
  });
});

function broadcastKeSemuaBrowser(data) {
    const dataString = JSON.stringify(data);
    wss.clients.forEach((client) => {
        if (client.readyState === client.OPEN) { 
        client.send(dataString);
        }
    });
}

// MQTT Connection
console.log("Mencoba terhubung ke Broker MQTT...");
const client = mqtt.connect(MQTT_BROKER, { clientId: MQTT_CLIENT_ID });
client.on('connect', () => {
  console.log(`[OK] Terhubung ke Broker MQTT sebagai: ${MQTT_CLIENT_ID}`);
  client.subscribe(MQTT_TOPIC_SENSOR, (err) => {
    if (!err) {
      console.log(`[OK] Berhasil subscribe ke topik: ${MQTT_TOPIC_SENSOR}`);
    }
  });
});

// MQTT Message Handler
client.on('message', async (topic, payload) => {
  const dataString = payload.toString();
  console.log(`[DATA MASUK] Topik: ${topic} | Pesan: ${dataString}`);
  try {
    const dataObj = JSON.parse(dataString);
    
    const buzzerValue = dataObj.buzzer || 'off';
    
    dataSensorTerakhir = {
        suhu: dataObj.suhu,
        pintu: dataObj.pintu,
        buzzer: buzzerValue, 
        waktu: new Date().toISOString()
    };
    
    console.log(`[DEBUG] Data yang akan disimpan - Suhu: ${dataObj.suhu}, Pintu: ${dataObj.pintu}, Buzzer: ${buzzerValue}`);
    
    broadcastKeSemuaBrowser(dataSensorTerakhir);

    const query = 'INSERT INTO data_sensor(suhu, pintu, buzzer) VALUES($1, $2, $3)';
    const values = [dataObj.suhu, dataObj.pintu, buzzerValue];

    try {
      await pool.query(query, values);
      console.log('[DB] OK: Data berhasil disimpan ke database.');
    } catch (dbErr) {
      console.error('[DB] ERROR: Gagal menyimpan data.', dbErr.stack);
    }

  } catch (e) {
    console.error(`[ERROR] Gagal mem-parsing JSON: ${e}`);
  }
});

// REST API ENDPOINTS

app.get('/api/status', (req, res) => {
  res.json({
    success: true,
    message: 'Server berjalan dengan baik',
    timestamp: new Date().toISOString(),
    mqtt_connected: client.connected,
    database_connected: pool.totalCount >= 0
  });
});

app.get('/api/sensor/latest', (req, res) => {
  console.log('[API] Request: GET /api/sensor/latest');
  res.json({
    success: true,
    data: dataSensorTerakhir
  });
});

app.get('/api/sensor/history', async (req, res) => {
  try {
    const limit = Math.min(parseInt(req.query.limit) || 50, 500);
    const offset = parseInt(req.query.offset) || 0;
    
    console.log(`[API] Request: GET /api/sensor/history?limit=${limit}&offset=${offset}`);
    
    const query = `
      SELECT id, suhu, pintu, buzzer, waktu 
      FROM data_sensor 
      ORDER BY waktu DESC 
      LIMIT $1 OFFSET $2
    `;
    
    const result = await pool.query(query, [limit, offset]);
    
    // Hitung total records
    const countResult = await pool.query('SELECT COUNT(*) as total FROM data_sensor');
    const totalRecords = parseInt(countResult.rows[0].total);
    
    res.json({
      success: true,
      data: result.rows,
      pagination: {
        limit: limit,
        offset: offset,
        total: totalRecords,
        returned: result.rows.length
      }
    });
  } catch (error) {
    console.error('[API] ERROR pada /api/sensor/history:', error);
    res.status(500).json({
      success: false,
      message: 'Gagal mengambil data history',
      error: error.message
    });
  }
});

app.get('/api/sensor/history/range', async (req, res) => {
  try {
    const { start, end } = req.query;
    
    if (!start || !end) {
      return res.status(400).json({
        success: false,
        message: 'Parameter start dan end harus diisi (format ISO 8601)'
      });
    }
    
    console.log(`[API] Request: GET /api/sensor/history/range?start=${start}&end=${end}`);
    
    const query = `
      SELECT id, suhu, pintu, buzzer, waktu 
      FROM data_sensor 
      WHERE waktu BETWEEN $1 AND $2
      ORDER BY waktu DESC
    `;
    
    const result = await pool.query(query, [start, end]);
    
    res.json({
      success: true,
      data: result.rows,
      count: result.rows.length,
      range: { start, end }
    });
  } catch (error) {
    console.error('[API] ERROR pada /api/sensor/history/range:', error);
    res.status(500).json({
      success: false,
      message: 'Gagal mengambil data berdasarkan rentang waktu',
      error: error.message
    });
  }
});

app.get('/api/sensor/stats', async (req, res) => {
  try {
    console.log('[API] Request: GET /api/sensor/stats');
    
    const query = `
      SELECT 
        AVG(suhu) as suhu_rata_rata,
        MIN(suhu) as suhu_minimum,
        MAX(suhu) as suhu_maximum,
        COUNT(*) as total_records,
        COUNT(CASE WHEN pintu = 'terbuka' THEN 1 END) as total_pintu_terbuka,
        COUNT(CASE WHEN pintu = 'tertutup' THEN 1 END) as total_pintu_tertutup,
        COUNT(CASE WHEN buzzer = 'on' THEN 1 END) as total_buzzer_on
      FROM data_sensor
      WHERE waktu > NOW() - INTERVAL '24 hours'
    `;
    
    const result = await pool.query(query);
    
    res.json({
      success: true,
      data: {
        suhu_rata_rata: parseFloat(result.rows[0].suhu_rata_rata).toFixed(2),
        suhu_minimum: parseFloat(result.rows[0].suhu_minimum).toFixed(2),
        suhu_maximum: parseFloat(result.rows[0].suhu_maximum).toFixed(2),
        total_records: parseInt(result.rows[0].total_records),
        total_pintu_terbuka: parseInt(result.rows[0].total_pintu_terbuka),
        total_pintu_tertutup: parseInt(result.rows[0].total_pintu_tertutup),
        total_buzzer_on: parseInt(result.rows[0].total_buzzer_on)
      },
      period: 'Last 24 hours'
    });
  } catch (error) {
    console.error('[API] ERROR pada /api/sensor/stats:', error);
    res.status(500).json({
      success: false,
      message: 'Gagal mengambil statistik',
      error: error.message
    });
  }
});

app.post('/api/control/servo', (req, res) => {
  try {
    const { action } = req.body;
    
    console.log(`[API] Request: POST /api/control/servo - Action: ${action}`);
    
    if (!action || (action !== 'TUTUP' && action !== 'BUKA')) {
      return res.status(400).json({
        success: false,
        message: 'Action harus "TUTUP" atau "BUKA".'
      });
    }
    
    // Publish ke MQTT  
    client.publish('lemari/perintah/servo', action);
    console.log(`[API] -> (MQTT) Mengirim ${action} ke ESP32`);
    
    res.json({
      success: true,
      message: `Perintah ${action} servo berhasil dikirim`,
      action: action,
      timestamp: new Date().toISOString()
    });
  } catch (error) {
    console.error('[API] ERROR pada /api/control/servo:', error);
    res.status(500).json({
      success: false,
      message: 'Gagal mengirim perintah servo',
      error: error.message
    });
  }
});

app.post('/api/control/buzzer', (req, res) => {
  try {
    const { state } = req.body;
    
    console.log(`[API] Request: POST /api/control/buzzer - State: ${state}`);
    
    if (!state || (state !== 'ON' && state !== 'OFF')) {
      return res.status(400).json({
        success: false,
        message: 'State harus "ON" atau "OFF"'
      });
    }
    
    // Publish ke MQTT
    client.publish('lemari/perintah/buzzer', state);
    console.log(`[API] -> (MQTT) Mengirim buzzer ${state} ke ESP32`);
    
    res.json({
      success: true,
      message: `Buzzer ${state} berhasil dikirim`,
      state: state,
      timestamp: new Date().toISOString()
    });
  } catch (error) {
    console.error('[API] ERROR pada /api/control/buzzer:', error);
    res.status(500).json({
      success: false,
      message: 'Gagal mengirim perintah buzzer',
      error: error.message
    });
  }
});

app.delete('/api/sensor/history/clear', async (req, res) => {
  try {
    console.log('[API] Request: DELETE /api/sensor/history/clear - WARNING!');
    
    const result = await pool.query('DELETE FROM data_sensor');
    
    res.json({
      success: true,
      message: 'Semua history data berhasil dihapus',
      deleted_count: result.rowCount
    });
  } catch (error) {
    console.error('[API] ERROR pada /api/sensor/history/clear:', error);
    res.status(500).json({
      success: false,
      message: 'Gagal menghapus history data',
      error: error.message
    });
  }
});

// WEB DASHBOARD
app.get('/', (req, res) => {
  res.sendFile(path.join(__dirname, 'index.html'));
});

// 404 HANDLER 
app.use((req, res) => {
  res.status(404).json({
    success: false,
    message: 'Endpoint tidak ditemukan',
    available_endpoints: [
      'GET /api/status',
      'GET /api/sensor/latest',
      'GET /api/sensor/history',
      'GET /api/sensor/history/range',
      'GET /api/sensor/stats',
      'POST /api/control/servo',
      'POST /api/control/buzzer',
      'DELETE /api/sensor/history/clear'
    ]
  });
});

// START SERVER
server.listen(PORT, '0.0.0.0', () => {
  console.log(`[OK] Server Web & API berjalan di http://0.0.0.0:${PORT}`);
  console.log(`[OK] Dapat diakses dari IP lokal: http://10.150.254.187:${PORT}`);
  console.log(`[INFO] API Endpoints tersedia di http://localhost:${PORT}/api/...`);
}); 