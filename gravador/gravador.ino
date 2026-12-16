const byte DATA_PINS[8] = {2, 3, 4, 5, 6, 7, 8, 9};

const byte SER_PIN = 10;
const byte CLOCK_PIN = 11;
const byte LATCH_PIN = 12;

const byte CE_PIN = A0;
const byte OE_PIN = A1;
const byte WE_PIN = A2;

void setAddress(unsigned int address) {
  digitalWrite(LATCH_PIN, LOW);
  shiftOut(SER_PIN, CLOCK_PIN, MSBFIRST, (address >> 8) & 0x7F);
  shiftOut(SER_PIN, CLOCK_PIN, MSBFIRST, address & 0xFF);
  digitalWrite(LATCH_PIN, HIGH);
}

void writeEEPROM(unsigned int address, byte value) {
  digitalWrite(CE_PIN, HIGH);
  digitalWrite(OE_PIN, HIGH);
  digitalWrite(WE_PIN, HIGH);

  setAddress(address);

  for (byte bit = 0; bit < 8; bit++) {
    pinMode(DATA_PINS[bit], OUTPUT);
    digitalWrite(DATA_PINS[bit], (value >> bit) & 1);
  }

  digitalWrite(CE_PIN, LOW);
  delayMicroseconds(1);

  digitalWrite(WE_PIN, LOW);
  delayMicroseconds(10);
  digitalWrite(WE_PIN, HIGH);

  digitalWrite(CE_PIN, HIGH);
  delay(50);
}

int hexValue(char c) {
  if (c >= '0' && c <= '9') return c - '0';
  if (c >= 'A' && c <= 'F') return c - 'A' + 10;
  if (c >= 'a' && c <= 'f') return c - 'a' + 10;
  return -1;
}

void setup() {
  Serial.begin(115200);

  pinMode(SER_PIN, OUTPUT);
  pinMode(CLOCK_PIN, OUTPUT);
  pinMode(LATCH_PIN, OUTPUT);

  pinMode(CE_PIN, OUTPUT);
  pinMode(OE_PIN, OUTPUT);
  pinMode(WE_PIN, OUTPUT);

  digitalWrite(CE_PIN, HIGH);
  digitalWrite(OE_PIN, HIGH);
  digitalWrite(WE_PIN, HIGH);
}

void loop() {
  if (Serial.available()) {
    String comando = Serial.readStringUntil('\n');
    comando.trim();

    if (comando.length() != 6) {
      Serial.println("E");
      return;
    }

    unsigned long address = 0;
    unsigned int value = 0;

    for (byte i = 0; i < 4; i++) {
      int n = hexValue(comando[i]);
      if (n < 0) {
        Serial.println("E");
        return;
      }
      address = (address << 4) | n;
    }

    for (byte i = 4; i < 6; i++) {
      int n = hexValue(comando[i]);
      if (n < 0) {
        Serial.println("E");
        return;
      }
      value = (value << 4) | n;
    }

    if (address > 0x7FFF) {
      Serial.println("E");
      return;
    }

    writeEEPROM((unsigned int)address, (byte)value);
    Serial.println("K");
  }
}
