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

byte readEEPROM(unsigned int address) {
  digitalWrite(CE_PIN, HIGH);
  digitalWrite(OE_PIN, HIGH);
  digitalWrite(WE_PIN, HIGH);

  for (byte bit = 0; bit < 8; bit++) {
    pinMode(DATA_PINS[bit], INPUT);
    digitalWrite(DATA_PINS[bit], LOW);
  }

  setAddress(address);

  digitalWrite(CE_PIN, LOW);
  digitalWrite(OE_PIN, LOW);
  delayMicroseconds(5);

  byte value = 0;

  for (byte bit = 0; bit < 8; bit++) {
    if (digitalRead(DATA_PINS[bit])) {
      value |= (1 << bit);
    }
  }

  digitalWrite(OE_PIN, HIGH);
  digitalWrite(CE_PIN, HIGH);

  return value;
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

  digitalWrite(CLOCK_PIN, LOW);
  digitalWrite(LATCH_PIN, LOW);
}

void loop() {
  if (!Serial.available()) return;

  char comando = Serial.read();

  if (comando == 'R') {
    for (unsigned int address = 0; address < 32768; address++) {
      byte valor = readEEPROM(address);

      Serial.write((byte)(address >> 8));
      Serial.write((byte)(address & 0xFF));
      Serial.write(valor);
    }
  }

  if (comando == 'T') {
    const unsigned int enderecos[] = {
  0x0000, 0x7FE0, 0x7FFF
};

    for (byte i = 0; i < 3; i++) {
      for (byte repeticao = 0; repeticao < 5; repeticao++) {
        byte valor = readEEPROM(enderecos[i]);

        Serial.write((byte)(enderecos[i] >> 8));
        Serial.write((byte)(enderecos[i] & 0xFF));
        Serial.write(valor);
      }
    }
  }
}
