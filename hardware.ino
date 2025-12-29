#include <Arduino.h>
#include <ESP32Servo.h>
#include <WiFi.h>
#include <WiFiClientSecure.h>
#include <time.h>

// =================================================
// ================= AMAZON ROOT CA ================
// =================================================
static const char AWS_ROOT_CA[] PROGMEM = R"EOF(
-----BEGIN CERTIFICATE-----
MIIDQTCCAimgAwIBAgITBmyfz5m/jAo54vB4ikPmljZbyjANBgkqhkiG9w0BAQsF
ADA5MQswCQYDVQQGEwJVUzEPMA0GA1UEChMGQW1hem9uMRkwFwYDVQQDExBBbWF6
b24gUm9vdCBDQSAxMB4XDTE1MDUyNjAwMDAwMFoXDTM4MDExNzAwMDAwMFowOTEL
MAkGA1UEBhMCVVMxDzANBgNVBAoTBkFtYXpvbjEZMBcGA1UEAxMQQW1hem9uIFJv
b3QgQ0EgMTCCASIwDQYJKoZIhvcNAQEBBQADggEPADCCAQoCggEBALJ4gHHKeNXj
ca9HgFB0fW7Y14h29Jlo91ghYPl0hAEvrAIthtOgQ3pOsqTQNroBvo3bSMgHFzZM
9O6II8c+6zf1tRn4SWiw3te5djgdYZ6k/oI2peVKVuRF4fn9tBb6dNqcmzU5L/qw
IFAGbHrQgLKm+a/sRxmPUDgH3KKHOVj4utWp+UhnMJbulHheb4mjUcAwhmahRWa6
VOujw5H5SNz/0egwLX0tdHA114gk957EWW67c4cX8jJGKLhD+rcdqsq08p8kDi1L
93FcXmn/6pUCyziKrlA4b9v7LWIbxcceVOF34GfID5yHI9Y/QCB/IIDEgEw+OyQm
jgSubJrIqg0CAwEAAaNCMEAwDwYDVR0TAQH/BAUwAwEB/zAOBgNVHQ8BAf8EBAMC
AYYwHQYDVR0OBBYEFIQYzIU07LwMlJQuCFmcx7IQTgoIMA0GCSqGSIb3DQEBCwUA
A4IBAQCY8jdaQZChGsV2USggNiMOruYou6r4lK5IpDB/G/wkjUu0yKGX9rbxenDI
U5PMCCjjmCXPI6T53iHTfIUJrU6adTrCC2qJeHZERxhlbI1Bjjt/msv0tadQ1wUs
N+gDS63pYaACbvXy8MWy7Vu33PqUXHeeE6V/Uq2V8viTO96LXFvKWlJbYK8U90vv
o/ufQJVtMVT8QtPHRh8jrdkPSHCa2XV4cdFyQzR1bldZwgJcJmApzyMZFo6IQ6XU
5MsI+yMRQ+hDKXJioaldXgjUkK642M4UwtBV8ob2xJNDd2ZhwLnoQdeXeGADbkpy
rqXRfboQnoZsG4q5WTP468SQvvG5
-----END CERTIFICATE-----
)EOF";

// =================================================
// ================= WIFI ==========================
// =================================================
const char* WIFI_SSID = "hpandroid";
const char* WIFI_PASS = "shreyas123";

// =================================================
// ================= APIs ==========================
// =================================================
const char* DATA_HOST = "re1b87qs3l.execute-api.eu-north-1.amazonaws.com";
const char* DATA_PATH = "/prod/readings";

const char* CMD_HOST  = "bthdzi7mzg32kcoz6ovrfhuquu0iwhih.lambda-url.eu-north-1.on.aws";
const char* CMD_PATH  = "/?action=read";

// =================================================
// ================= PINS ==========================
// =================================================
#define PH_PIN     35
#define TEMP_PIN   34
#define RELAY_PIN  26
#define SERVO_PIN  13

// =================================================
// ================= CONSTANTS =====================
// =================================================
#define VREF 3.3
#define ADC_MAX 4095.0
#define AVERAGE_COUNT 10

#define SERVO_STOP 90
#define SERVO_FWD  120
#define MOVE_TIME  200
#define TOTAL_SECTIONS 8

// =================================================
// ================= GLOBALS =======================
// =================================================
Servo feederServo;
bool pumpState = false;

int  currentSection = 0;
bool restockNeeded  = false;

float fakeTemperature = 18.0;
float tempStep = 0.15;

// =================================================
// ================= TIME ==========================
// =================================================
void syncTime() {
  configTime(0, 0, "pool.ntp.org", "time.nist.gov");
  time_t now;
  while (time(&now) < 1700000000) delay(500);
}

String isoTimestamp() {
  time_t now;
  struct tm t;
  time(&now);
  gmtime_r(&now, &t);
  char buf[25];
  strftime(buf, sizeof(buf), "%Y-%m-%dT%H:%M:%SZ", &t);
  return String(buf);
}

// =================================================
// ================= WIFI ==========================
// =================================================
void connectWiFi() {
  WiFi.mode(WIFI_STA);
  WiFi.begin(WIFI_SSID, WIFI_PASS);
  while (WiFi.status() != WL_CONNECTED) delay(500);
  Serial.println("[WiFi] Connected");
}

// =================================================
// ================= ACTUATORS =====================
// =================================================
void togglePump() {
  pumpState = !pumpState;
  digitalWrite(RELAY_PIN, pumpState ? LOW : HIGH);
  Serial.println(pumpState ? "[PUMP] ON" : "[PUMP] OFF");
}

void feedOnce() {
  if (restockNeeded) {
    Serial.println("[FEED] ❌ RESTOCK REQUIRED – FEED BLOCKED");
    return;
  }

  feederServo.attach(SERVO_PIN, 500, 2500);
  feederServo.write(SERVO_FWD);
  delay(MOVE_TIME);
  feederServo.write(SERVO_STOP);
  delay(100);
  feederServo.detach();

  currentSection++;
  Serial.print("[FEED] Dispensed section ");
  Serial.println(currentSection);

  if (currentSection >= TOTAL_SECTIONS) {
    restockNeeded = true;
    Serial.println("[FEED] ⚠️ ALL 8 SECTIONS USED – RESTOCK REQUIRED");
  }
}

void resetFeeder() {
  currentSection = 0;
  restockNeeded = false;
  Serial.println("[FEED] ✅ Feeder reset – ready for use");
}

// =================================================
// ================= COMMAND POLL ==================
// =================================================
void pollCommandAPI() {
  WiFiClientSecure client;
  client.setCACert(AWS_ROOT_CA);

  if (!client.connect(CMD_HOST, 443)) return;

  client.println(String("GET ") + CMD_PATH + " HTTP/1.1");
  client.println(String("Host: ") + CMD_HOST);
  client.println("Connection: close");
  client.println();

  client.readStringUntil('\n');
  while (client.connected()) {
    String line = client.readStringUntil('\n');
    if (line == "\r" || line.length() <= 1) break;
  }

  String body;
  while (client.available()) body += client.readString();
  body.trim();

  if (body.indexOf("pump") >= 0) togglePump();
  else if (body.indexOf("feed") >= 0) feedOnce();
  else if (body.indexOf("reset") >= 0) resetFeeder();

  client.stop();
}

// =================================================
// ================= DATA POST =====================
// =================================================
void postSensorData(float ph, float turbidity, float temperature) {
  WiFiClientSecure client;
  client.setCACert(AWS_ROOT_CA);

  if (!client.connect(DATA_HOST, 443)) return;

  String payload =
    "{"
    "\"sensorId\":\"esp32-node-1\","
    "\"farmId\":\"pond-B\","
    "\"temperature\":" + String(temperature, 2) + ","
    "\"turbidity\":" + String(turbidity, 2) + ","
    "\"ph\":" + String(ph, 2) + ","
    "\"restock\":" + String(restockNeeded ? "true" : "false") + ","
    "\"timestamp\":\"" + isoTimestamp() + "\""
    "}";

  client.println(String("POST ") + DATA_PATH + " HTTP/1.1");
  client.println(String("Host: ") + DATA_HOST);
  client.println("Content-Type: application/json");
  client.println("Content-Length: " + String(payload.length()));
  client.println("Connection: close");
  client.println();
  client.print(payload);

  client.stop();
}

// =================================================
// ================= SETUP =========================
// =================================================
void setup() {
  Serial.begin(115200);
  pinMode(RELAY_PIN, OUTPUT);
  digitalWrite(RELAY_PIN, HIGH);

  connectWiFi();
  syncTime();
}

// =================================================
// ================= LOOP ==========================
// =================================================
void loop() {

  static int phSum = 0, tempSum = 0, samples = 0;
  static unsigned long lastCmdPoll = 0;

  phSum += analogRead(PH_PIN);
  tempSum += analogRead(TEMP_PIN);
  samples++;

  if (samples >= AVERAGE_COUNT) {

    float phVoltage = (phSum / AVERAGE_COUNT) * (VREF / ADC_MAX);
    float ph = 7.0 + ((2.5 - phVoltage) * 3.0);

    float temperature = fakeTemperature;
    fakeTemperature += tempStep;
    if (fakeTemperature >= 22 || fakeTemperature <= 11) tempStep = -tempStep;

    float turbidity = random(450, 500) / 10.0;

    postSensorData(ph, turbidity, temperature);
    phSum = tempSum = samples = 0;
  }

  if (millis() - lastCmdPoll >= 10000) {
    lastCmdPoll = millis();
    pollCommandAPI();
  }

  delay(2000);
}
