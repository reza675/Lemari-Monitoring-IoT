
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
let dataSensorTerakhir = {
  suhu: 0,
  pintu: "tertutup",
  buzzer: "OFF",
  waktu: new Date().toISOString()
};

// membaca koneksi dari 'DATABASE_URL' di file .env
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

// Logika WebSocket (Tidak berubah)
wss.on('connection', (ws) => {
  console.log('[INFO] Browser terhubung ke WebSocket.');
  ws.send(JSON.stringify(dataSensorTerakhir));
  ws.on('close', () => { console.log('[INFO] Browser terputus.'); });

  ws.on('message', (message) => {
    try {
      const data = JSON.parse(message);
      console.log('[PERINTAH DARI BROWSER]', data);
      
      if (data.perintah === 'TUTUP_PAKSA') {
        client.publish('lemari/perintah/servo', 'TUTUP_PAKSA');
        console.log('-> (MQTT) Mengirim TUTUP_PAKSA ke ESP32 (Memicu servo kick)');
      } 
      else if (data.perintah === 'BUKA_SERVO' || data.perintah === 'TUTUP_SERVO') {
         client.publish('lemari/perintah/servo', 'TUTUP_PAKSA');
         console.log('-> (MQTT) Mengkonversi perintah lama menjadi: TUTUP_PAKSA');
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


// 'async' untuk menunggu database
client.on('message', async (topic, payload) => {
  const dataString = payload.toString();
  console.log(`[DATA MASUK] Topik: ${topic} | Pesan: ${dataString}`);
  try {
    const dataObj = JSON.parse(dataString);
    
    // Pastikan buzzer ada nilai default jika tidak dikirim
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


// Rute API (Tidak berubah)
app.get('/', (req, res) => {
  res.sendFile(path.join(__dirname, 'index.html'));
});

// Jalankan Server (Tidak berubah)
server.listen(PORT, () => {
  console.log(`[OK] Server Web & API berjalan di http://localhost:${PORT}`);
});