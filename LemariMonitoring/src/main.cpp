#include <WiFi.h>
#include <PubSubClient.h>
#include <OneWire.h>
#include <DallasTemperature.h>
#include <ESP32Servo.h> 

// --- Konfigurasi Jaringan ---
const char* WIFI_SSID = "Wokwi-GUEST"; 
const char* WIFI_PASSWORD = "";

// --- Konfigurasi MQTT ---
const char* MQTT_BROKER = "broker.emqx.io";
const int MQTT_PORT = 1883;
const char* MQTT_USER = ""; 
const char* MQTT_PASSWORD = "";
const char* MQTT_CLIENT_ID = "LemariPendingin_ESP32_01"; 

// --- Konfigurasi Topik MQTT ---
#define MQTT_TOPIC_SENSOR "lemari/sensor"
#define MQTT_TOPIC_CMD_BUZZER "lemari/perintah/buzzer"
#define MQTT_TOPIC_CMD_SERVO  "lemari/perintah/servo"

// --- Konfigurasi Pin ---
#define SENSOR_PIN  12  // DS18B20
#define DOOR_PIN    5   // TIDAK DIGUNAKAN DALAM LOGIKA INI
#define SERVO_PIN   2   // Servo 
#define BUZZER_PIN  4   // Buzzer

// --- Inisialisasi Library ---
WiFiClient espClient;
PubSubClient client(espClient);
OneWire oneWire(SENSOR_PIN);
DallasTemperature sensors(&oneWire);
Servo myServo; 

// --- Variabel Global ---
long lastMsgTime = 0; 
char msg[150];        

// --- Variabel Logika Alarm ---
const long DURASI_ALARM_BUZZER = 30000; // 30 detik
const long DURASI_AUTOCLOSE = 40000; // 40 detik
unsigned long waktuPintuTerbuka = 0;   
bool timerPintuBerjalan = false;       

// --- Variabel Kontrol Buzzer ---
bool statusBuzzerLokal = false; 
bool statusBuzzerRemot = false; 
bool isBuzzerOn = false;

// --- VARIABEL KUNCI (VIRTUAL DOOR SENSOR) ---
bool isPintuTerbuka = false; // false = tertutup, true = terbuka

/**
 * @brief Fungsi callback untuk pesan MQTT yang masuk.
 */
void callback(char* topic, byte* payload, unsigned int length) {
  Serial.print("Pesan diterima di topik [");
  Serial.print(topic);
  Serial.print("] ");

  String payloadString = "";
  for (int i = 0; i < length; i++) {
    payloadString += (char)payload[i];
  }
  Serial.println(payloadString);

  // Logika untuk Buzzer
  if (strcmp(topic, MQTT_TOPIC_CMD_BUZZER) == 0) {
    if (payloadString == "ON") {
      statusBuzzerRemot = true;
      Serial.println("-> Perintah Remot: Buzzer ON");
    } else {
      statusBuzzerRemot = false;
      Serial.println("-> Perintah Remot: Buzzer OFF");
    }
  }

  // Logika untuk Servo (Sekarang juga mengontrol status pintu)
  if (strcmp(topic, MQTT_TOPIC_CMD_SERVO) == 0) {
    if (payloadString == "BUKA") {
      myServo.write(90); 
      isPintuTerbuka = true; // <-- LINK VIRTUAL
      Serial.println("-> Servo BUKA (90 deg)");
    } else { // Asumsi pesan lainnya berarti "TUTUP"
      myServo.write(0);  
      isPintuTerbuka = false; // <-- LINK VIRTUAL
      Serial.println("-> Servo TUTUP (0 deg)");
    }
  }
}

// --- FUNGSI STANDAR (Tidak berubah) ---
void setupWifi() {
  delay(10);
  Serial.println();
  Serial.print("Menghubungkan ke ");
  Serial.println(WIFI_SSID);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println("\nWiFi terhubung!");
  Serial.print("Alamat IP: ");
  Serial.println(WiFi.localIP());
}

void reconnect() {
  while (!client.connected()) {
    Serial.print("Mencoba koneksi MQTT...");
    if (client.connect(MQTT_CLIENT_ID, MQTT_USER, MQTT_PASSWORD)) {
      Serial.println("terhubung!");
      client.subscribe(MQTT_TOPIC_CMD_BUZZER);
      client.subscribe(MQTT_TOPIC_CMD_SERVO);
      Serial.println("Berhasil subscribe ke topik perintah.");
    } else {
      Serial.print("gagal, rc=");
      Serial.print(client.state());
      Serial.println(" coba lagi dalam 5 detik");
      delay(5000);
    }
  }
}


// --- FUNGSI LOGIKA (MODIFIKASI) ---

/**
 * @brief Cek status pintu dan aktifkan alarm + auto-close.
 */
void handleDoorAlarm() {
  unsigned long now = millis();

  if (isPintuTerbuka) { // Pintu TERBUKA (secara virtual)
    if (!timerPintuBerjalan) {
      // Pintu BARU SAJA dibuka, mulai timernya
      waktuPintuTerbuka = now;
      timerPintuBerjalan = true;
      Serial.println("Pintu terbuka (via servo), timer 30/40 detik dimulai...");
    } else {
      // Pintu MASIH terbuka, cek timer
      
      // Cek Timer 30 Detik (Buzzer)
      if (now - waktuPintuTerbuka > DURASI_ALARM_BUZZER) {
        if (!statusBuzzerLokal) { 
            Serial.println("ALARM: Pintu terbuka > 30 detik! Buzzer ON.");
        }
        statusBuzzerLokal = true; 
      }
      
      // Cek Timer 40 Detik (Auto-Close)
      if (now - waktuPintuTerbuka > DURASI_AUTOCLOSE) {
          Serial.println("AUTOCLOSE: Pintu terbuka > 40 detik! Menutup otomatis...");
          myServo.write(0);     // Tutup servo
          isPintuTerbuka = false; // Set status pintu virtual jadi tertutup
          // timerPintuBerjalan dan statusBuzzerLokal akan direset
          // di blok 'else' di bawah pada putaran loop berikutnya.
      }
    }
  } else { // Pintu TERTUTUP (secara virtual)
    if (timerPintuBerjalan) {
      // Pintu baru saja ditutup, reset semuanya
      Serial.println("Pintu ditutup (via servo), timer direset.");
    }
    timerPintuBerjalan = false;
    statusBuzzerLokal = false; 
  }
}

void handleBuzzerControl() {
  if (statusBuzzerLokal || statusBuzzerRemot) {
    digitalWrite(BUZZER_PIN, HIGH);
    isBuzzerOn = true;
  } else {
    digitalWrite(BUZZER_PIN, LOW);
    isBuzzerOn = false;
  }
}

void handleSensorPublishing() {
  long now = millis();  
  if (now - lastMsgTime > 5000) { 
    lastMsgTime = now;

    sensors.requestTemperatures(); 
    float suhu = sensors.getTempCByIndex(0);
    
    if (suhu == -127.00) {
      Serial.println("Gagal membaca suhu dari sensor!");
      return; 
    }

    String statusPintuStr = (isPintuTerbuka) ? "terbuka" : "tertutup";
    String statusBuzzerStr = (isBuzzerOn) ? "on" : "off";

    // Buat JSON secara manual untuk memastikan semua field ada
    String jsonMsg = "{\"suhu\":" + String(suhu, 2) + 
                     ",\"pintu\":\"" + statusPintuStr + 
                     "\",\"buzzer\":\"" + statusBuzzerStr + "\"}";

    Serial.print("Publish pesan: {suhu:");
    Serial.print(suhu);
    Serial.print(", pintu:");
    Serial.print(statusPintuStr);
    Serial.print(", buzzer:");
    Serial.print(statusBuzzerStr);
    Serial.println("}");
    
    client.publish(MQTT_TOPIC_SENSOR, jsonMsg.c_str());
  }
}

// --- FUNGSI STANDAR (setup() sedikit berubah) ---
void setup() {
  Serial.begin(115200);
  
  // pinMode(DOOR_PIN, INPUT); // <-- TIDAK DIPAKAI LAGI
  pinMode(BUZZER_PIN, OUTPUT);
  digitalWrite(BUZZER_PIN, LOW); 

  sensors.begin();
  myServo.attach(SERVO_PIN);
  myServo.write(0); // Mulai dengan servo tertutup
  
  setupWifi();
  
  client.setServer(MQTT_BROKER, MQTT_PORT);
  client.setCallback(callback);
}

void loop() {
  if (!client.connected()) {
    reconnect();
  }
  client.loop(); 

  handleSensorPublishing(); 
  handleDoorAlarm();        
  handleBuzzerControl();    
}