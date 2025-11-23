#include <WiFi.h>
#include <PubSubClient.h>
#include <OneWire.h>
#include <DallasTemperature.h>
#include <ESP32Servo.h>

const char* WIFI_SSID = "kapanyah";
const char* WIFI_PASSWORD = "reza58912";
const char* MQTT_BROKER = "broker.emqx.io";
const int MQTT_PORT = 1883;
const char* MQTT_USER = "";
const char* MQTT_PASSWORD = "";
const char* MQTT_CLIENT_ID = "LemariPendingin_ESP32_01";

#define MQTT_TOPIC_SENSOR "lemari/sensor"
#define MQTT_TOPIC_CMD_BUZZER "lemari/perintah/buzzer"
#define MQTT_TOPIC_CMD_SERVO "lemari/perintah/servo"

#define SENSOR_PIN 18
#define DOOR_PIN 5
#define SERVO_PIN 27
#define SERVO2_PIN 26
#define BUZZER_PIN 4
#define LED_HIJAU_PIN 13
#define LED_MERAH_PIN 14
#define TRIG_PIN 32
#define ECHO_PIN 33

const float BATAS_SUHU_PANAS = 35.0; 
const long DURASI_ALARM_BUZZER = 30000;
const long DURASI_AUTOCLOSE = 40000;
const int JARAK_DETEKSI_BUKA = 5; 
const long DURASI_TAHAN_SENSOR = 3000; 

WiFiClient espClient;
PubSubClient client(espClient);
OneWire oneWire(SENSOR_PIN);
DallasTemperature sensors(&oneWire);
Servo myServo;
Servo myServo2;

long lastMsgTime = 0;
unsigned long waktuPintuTerbuka = 0;
bool timerPintuBerjalan = false;

bool statusBuzzerLokal = false;
bool statusBuzzerRemot = false;
bool statusBuzzerSuhu = false;
bool isBuzzerOn = false;

bool isPintuTerbuka = false;
unsigned long waktuMulaiDeteksiTangan = 0;
bool tanganTerdeteksi = false;

void callback(char* topic, byte* payload, unsigned int length) {
  String payloadString = "";
  for (int i = 0; i < length; i++) {
    payloadString += (char)payload[i];
  }
  Serial.print("Pesan masuk ["); Serial.print(topic); Serial.print("]: "); Serial.println(payloadString);

  if (strcmp(topic, MQTT_TOPIC_CMD_BUZZER) == 0) {
    if (payloadString == "ON") {
      statusBuzzerRemot = true;
    } else {
      statusBuzzerRemot = false;
    }
  }

  if (strcmp(topic, MQTT_TOPIC_CMD_SERVO) == 0) {
    if (payloadString == "TUTUP") {
      tutupPintuHalus();
    } else if (payloadString == "BUKA") { // Tambahan perintah BUKA manual via MQTT
      bukaPintuOtomatis();
    }
  }
}

void setupWifi() {
  delay(10);
  Serial.print("Menghubungkan ke WiFi: "); Serial.println(WIFI_SSID);
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println("\nWiFi Terhubung!");
}

void reconnect() {
  while (!client.connected()) {
    Serial.print("Koneksi MQTT...");
    if (client.connect(MQTT_CLIENT_ID, MQTT_USER, MQTT_PASSWORD)) {
      Serial.println("Terhubung!");
      client.subscribe(MQTT_TOPIC_CMD_BUZZER);
      client.subscribe(MQTT_TOPIC_CMD_SERVO);
    } else {
      Serial.print("Gagal, rc="); Serial.print(client.state()); delay(5000);
    }
  }
}

long bacaJarak() {
  digitalWrite(TRIG_PIN, LOW);
  delayMicroseconds(2);
  digitalWrite(TRIG_PIN, HIGH);
  delayMicroseconds(10);
  digitalWrite(TRIG_PIN, LOW);

  long duration = pulseIn(ECHO_PIN, HIGH, 30000); // Timeout 30ms biar tidak blocking lama
  if (duration == 0) return 999; // Jika timeout, anggap jauh
  return duration * 0.034 / 2;
}

void handleUltrasonicOpen() {
  if (isPintuTerbuka) {
    tanganTerdeteksi = false; 
    return;
  }

  long jarak = bacaJarak();
  if (jarak > 0 && jarak <= JARAK_DETEKSI_BUKA) {
    if (!tanganTerdeteksi) {
      waktuMulaiDeteksiTangan = millis();
      tanganTerdeteksi = true;
      Serial.println("SENSOR: Tangan terdeteksi... Tahan...");
    } else {
      if (millis() - waktuMulaiDeteksiTangan >= DURASI_TAHAN_SENSOR) {
        Serial.println("SENSOR: Valid 3 detik! Membuka Pintu...");
        digitalWrite(BUZZER_PIN, HIGH); delay(200); digitalWrite(BUZZER_PIN, LOW);
        bukaPintuOtomatis();
        tanganTerdeteksi = false; // Reset
      }
    }
  } else {
    if (tanganTerdeteksi) {
      Serial.println("SENSOR: Tangan menjauh/hilang. Reset.");
      tanganTerdeteksi = false;
    }
  }
}

void bukaPintuOtomatis() {
  Serial.println("SERVO: Membuka Pintu (0 & 180)...");
  myServo.write(0);
  myServo2.write(180);
  
  // Beri waktu servo bergerak
  delay(1000);
  isPintuTerbuka = true; // Update status logic
}

void tutupPintuHalus() {
  Serial.println("SERVO: Menutup Pintu (180 & 90)...");
  // Posisi TUTUP/KUNCI
  myServo.write(180); 
  myServo2.write(0));

  delay(1500);

  if (digitalRead(DOOR_PIN) == LOW) {
    Serial.println("SENSOR: Pintu tertutup rapat.");
    digitalWrite(BUZZER_PIN, LOW);
    digitalWrite(LED_MERAH_PIN, LOW);
    digitalWrite(LED_HIJAU_PIN, LOW); 
    isPintuTerbuka = false;
    statusBuzzerLokal = false;
    statusBuzzerRemot = false;
    // statusBuzzerSuhu biarkan saja (tergantung suhu)
    isBuzzerOn = false;
    timerPintuBerjalan = false; 
  } else {
    Serial.println("SENSOR: Pintu masih terbuka (Gagal nutup?)");
  }
  delay(1000); 
}

void handleDoorAlarm() {
  unsigned long now = millis();
  if (isPintuTerbuka) {
    if (!timerPintuBerjalan) {
      waktuPintuTerbuka = now;
      timerPintuBerjalan = true;
    } else {
      if (now - waktuPintuTerbuka > DURASI_ALARM_BUZZER && !statusBuzzerLokal) {
        statusBuzzerLokal = true;
      }
      if (now - waktuPintuTerbuka > DURASI_AUTOCLOSE) {
        tutupPintuHalus();
        waktuPintuTerbuka = millis();
      }
    }
  } else {
    timerPintuBerjalan = false;
    statusBuzzerLokal = false;
  }
}

void handleBuzzerControl() {
  if (statusBuzzerLokal || statusBuzzerRemot || statusBuzzerSuhu) {
    digitalWrite(BUZZER_PIN, HIGH);
    digitalWrite(LED_MERAH_PIN, HIGH);
    isBuzzerOn = true;
  } else {
    digitalWrite(BUZZER_PIN, LOW);
    digitalWrite(LED_MERAH_PIN, LOW);
    isBuzzerOn = false;
  }
}

void handleGreenLed() {
  if (isPintuTerbuka) digitalWrite(LED_HIJAU_PIN, HIGH);
  else digitalWrite(LED_HIJAU_PIN, LOW);
}

void handleSensorPublishing() {
  long now = millis();
  if (now - lastMsgTime > 5000) {
    lastMsgTime = now;
    sensors.requestTemperatures();
    float suhu = sensors.getTempCByIndex(0);

    if (suhu == -127.00) { Serial.println("Error: Sensor suhu!"); return; }

    // Logika Alarm Suhu
    if (suhu >= BATAS_SUHU_PANAS) statusBuzzerSuhu = true;
    else statusBuzzerSuhu = false;

    String statusPintuStr = (isPintuTerbuka) ? "terbuka" : "tertutup";
    String statusBuzzerStr = (isBuzzerOn) ? "on" : "off";

    Serial.print("[INFO] Suhu: "); Serial.print(suhu);
    Serial.print(" | Pintu: "); Serial.print(statusPintuStr);
    Serial.print(" | Buzzer: "); Serial.println(statusBuzzerStr);

    String jsonMsg = "{\"suhu\":" + String(suhu, 2) +
                     ",\"pintu\":\"" + statusPintuStr +
                     "\",\"buzzer\":\"" + statusBuzzerStr + "\"}";
    client.publish(MQTT_TOPIC_SENSOR, jsonMsg.c_str());
  }
}

void setup() {
  Serial.begin(115200);
  
  pinMode(DOOR_PIN, INPUT_PULLUP);
  pinMode(BUZZER_PIN, OUTPUT);
  pinMode(LED_HIJAU_PIN, OUTPUT);
  pinMode(LED_MERAH_PIN, OUTPUT);
  
  pinMode(TRIG_PIN, OUTPUT);
  pinMode(ECHO_PIN, INPUT);

  digitalWrite(BUZZER_PIN, LOW);
  
  sensors.begin();
  myServo.attach(SERVO_PIN);
  myServo.write(0); // Standby (Buka)
  myServo2.attach(SERVO2_PIN); 
  myServo2.write(180); // Standby (Buka)

  setupWifi();
  client.setServer(MQTT_BROKER, MQTT_PORT);
  client.setCallback(callback);
}

void loop() {
  if (!client.connected()) reconnect();
  client.loop();

  // Cek fisik pintu (switch) untuk update status real-time
  bool switchState = (digitalRead(DOOR_PIN) == HIGH); // (pintu buka)
  if (switchState && !isPintuTerbuka) isPintuTerbuka = true;
  else if (!switchState && isPintuTerbuka) isPintuTerbuka = false;

  handleUltrasonicOpen(); 
  handleSensorPublishing();
  handleDoorAlarm();
  handleBuzzerControl();
  handleGreenLed();
  
  delay(100);
}