#define Z80_RESET 7

void setup() {
  Serial.begin(115200);
  Serial1.begin(115200);

  // Configura o RESET do Z80
  pinMode(Z80_RESET, OUTPUT);
  digitalWrite(Z80_RESET, LOW);

  // Mantém o Z80 em reset por 1 segundo para estabilizar a RAM/ROM
  delay(1000);
  digitalWrite(Z80_RESET, HIGH);
}

void loop() {
  // Z80 -> Serial Monitor
  while (Serial1.available() > 0) {
    Serial.write(Serial1.read());
  }

  // Serial Monitor -> Z80
  while (Serial.available() > 0) {
    Serial1.write(Serial.read());
  }
}