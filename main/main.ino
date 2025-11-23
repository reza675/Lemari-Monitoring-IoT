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

// batas suhu
const float BATAS_SUHU_PANAS = 35.0; 

WiFiClient espClient;
PubSubClient client(espClient);
OneWire oneWire(SENSOR_PIN);
DallasTemperature sensors(&oneWire);
Servo myServo;
Servo myServo2;

long lastMsgTime = 0;
char msg[150];

const long DURASI_ALARM_BUZZER = 30000;
const long DURASI_AUTOCLOSE = 40000;
unsigned long waktuPintuTerbuka = 0;
bool timerPintuBerjalan = false;

bool statusBuzzerLokal = false;
bool statusBuzzerRemot = false;
bool isBuzzerOn = false;

bool statusBuzzerSuhu = false; 
bool isPintuTerbuka = false;

void callback(char* topic, byte* payload, unsigned int length) {
  Serial.print("Pesan masuk [");
  Serial.print(topic);
  Serial.print("]: ");

  String payloadString = "";
  for (int i = 0; i < length; i++) {
    payloadString += (char)payload[i];
  }
  Serial.println(payloadString);

  if (strcmp(topic, MQTT_TOPIC_CMD_BUZZER) == 0) {
    if (payloadString == "ON") {
      statusBuzzerRemot = true;
      Serial.println("Buzzer dinyalakan via Remote");
    } else {
      statusBuzzerRemot = false;
      Serial.println("Buzzer dimatikan via Remote");
    }
  }

  if (strcmp(topic, MQTT_TOPIC_CMD_SERVO) == 0) {
    if (payloadString == "TUTUP") {
      Serial.println("PERINTAH DITERIMA: Menutup Pintu Paksa");
      tutupPintuHalus();
    }
  }
}

void setupWifi() {
  delay(10);
  Serial.println();
  Serial.print("Menghubungkan ke WiFi: ");
  Serial.println(WIFI_SSID);

  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);

  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }

  Serial.println("");
  Serial.println("WiFi Terhubung!");
  Serial.print("IP Address: ");
  Serial.println(WiFi.localIP());
}

void reconnect() {
  while (!client.connected()) {
    Serial.print("Mencoba koneksi MQTT...");
    if (client.connect(MQTT_CLIENT_ID, MQTT_USER, MQTT_PASSWORD)) {
      Serial.println("Terhubung!");
      client.subscribe(MQTT_TOPIC_CMD_BUZZER);
      client.subscribe(MQTT_TOPIC_CMD_SERVO);
    } else {
      Serial.print("Gagal, rc=");
      Serial.print(client.state());
      Serial.println(" coba lagi dalam 5 detik");
      delay(5000);
    }
  }
}

void handleDoorAlarm() {
  unsigned long now = millis();

  if (isPintuTerbuka) {
    if (!timerPintuBerjalan) {
      waktuPintuTerbuka = now;
      timerPintuBerjalan = true;
      Serial.println("PINTU TERBUKA: Timer dimulai.");
    } else {
      if (now - waktuPintuTerbuka > DURASI_ALARM_BUZZER && !statusBuzzerLokal) {
        statusBuzzerLokal = true;
        Serial.println("ALARM LOKAL: Pintu terbuka terlalu lama!");
      }

      if (now - waktuPintuTerbuka > DURASI_AUTOCLOSE) {
        Serial.println("AUTOCLOSE: Menutup paksa pintu...");
        tutupPintuHalus();
        waktuPintuTerbuka = millis();
      }
    }
  } else {
    if (timerPintuBerjalan) {
      Serial.println("PINTU TERTUTUP: Timer direset.");
    }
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
  if (isPintuTerbuka) {
    digitalWrite(LED_HIJAU_PIN, HIGH);
  } else {
    digitalWrite(LED_HIJAU_PIN, LOW);
  }
}

void handleSensorPublishing() {
  long now = millis();
  if (now - lastMsgTime > 5000) { // Kirim setiap 5 detik
    lastMsgTime = now;

    sensors.requestTemperatures();
    float suhu = sensors.getTempCByIndex(0);

    // Debugging Suhu ke Serial Monitor
    Serial.print("Bacaan Sensor: ");
    Serial.print(suhu);
    Serial.println(" C");

    if (suhu == -127.00) {
      Serial.println("Error: Sensor suhu tidak terdeteksi!");
      return;
    }

    if (suhu >= BATAS_SUHU_PANAS) {
      if (!statusBuzzerSuhu) {
        Serial.println("PERINGATAN: Suhu mencapai batas! Menyalakan Buzzer.");
      }
      statusBuzzerSuhu = true;
    } else {
      if (statusBuzzerSuhu) {
        Serial.println("INFO: Suhu kembali normal. Mematikan Buzzer.");
      }
      statusBuzzerSuhu = false;
    }

    String statusPintuStr = (isPintuTerbuka) ? "terbuka" : "tertutup";
    String statusBuzzerStr = (isBuzzerOn) ? "on" : "off";

    Serial.println("-----------------------------");
    Serial.print("Suhu   : "); Serial.println(suhu);
    Serial.print("Pintu  : "); Serial.println(statusPintuStr);
    Serial.print("Buzzer : "); Serial.println(statusBuzzerStr);
    Serial.println("-----------------------------");

    String jsonMsg = "{\"suhu\":" + String(suhu, 2) +
                     ",\"pintu\":\"" + statusPintuStr +
                     "\",\"buzzer\":\"" + statusBuzzerStr + "\"}";

    Serial.print("Mengirim ke MQTT: ");
    Serial.println(jsonMsg);

    client.publish(MQTT_TOPIC_SENSOR, jsonMsg.c_str());
  }
}

void tutupPintuHalus() {
  Serial.println("Mulai gerakan: Servo1 (180°) & Servo2 (90°)...");
    myServo.write(180); 
    myServo2.write(180 - (180 / 2));

    delay(1500);

  if (digitalRead(DOOR_PIN) == LOW) {
    Serial.println("SENSOR: Pintu tertutup! Mematikan Alarm segera...");

    digitalWrite(BUZZER_PIN, LOW);
    digitalWrite(LED_MERAH_PIN, LOW);
    digitalWrite(LED_HIJAU_PIN, LOW); 

    isPintuTerbuka = false;
    statusBuzzerLokal = false;
    statusBuzzerRemot = false;
    // statusBuzzerSuhu TIDAK direset di sini karena kalau pintu nutup tapi suhu masih panas, buzzer harus tetap nyala
    
    isBuzzerOn = false;
    timerPintuBerjalan = false; 
  } else {
    Serial.println("SENSOR: Pintu masih terdeteksi terbuka (Gagal nutup?)");
  }

  Serial.println("Menahan posisi kunci 1 detik...");
  delay(1000); 
}

void setup() {
  Serial.begin(115200);
  Serial.println("Sistem Dimulai...");

  pinMode(DOOR_PIN, INPUT_PULLUP);
  pinMode(BUZZER_PIN, OUTPUT);
  pinMode(LED_HIJAU_PIN, OUTPUT);
  pinMode(LED_MERAH_PIN, OUTPUT);
  
  digitalWrite(BUZZER_PIN, LOW);
  digitalWrite(LED_HIJAU_PIN, LOW);
  digitalWrite(LED_MERAH_PIN, LOW);

  sensors.begin();
  myServo.attach(SERVO_PIN);
  myServo.write(0);
  myServo2.attach(SERVO2_PIN); 
  myServo2.write(180);

  setupWifi();

  client.setServer(MQTT_BROKER, MQTT_PORT);
  client.setCallback(callback);
}

void loop() {
  if (!client.connected()) {
    reconnect();
  }
  client.loop();

  bool currentDoorState = (digitalRead(DOOR_PIN) == HIGH);
  
  if(currentDoorState != isPintuTerbuka) {
    if(currentDoorState) Serial.println("EVENT: Pintu Dibuka");
    else Serial.println("EVENT: Pintu Ditutup");
  }
  
  isPintuTerbuka = currentDoorState;

  handleSensorPublishing();
  handleDoorAlarm();
  handleBuzzerControl(); 
  handleGreenLed();
}