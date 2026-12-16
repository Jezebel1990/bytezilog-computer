
/*
  BYTEZILOG - DIAGNOSTICO DE TENSAO
  Arduino Nano V3
  Leitura dos pinos A0 a A5
*/

const byte pinos[] = {A0, A1, A2, A3, A4, A5};
const char* nomes[] = {"A0", "A1", "A2", "A3", "A4", "A5"};

void setup() {
  Serial.begin(115200);

  // Todos os pinos ficam como entrada.
  // CE, OE e WE da EEPROM ficam protegidos
  // pelos resistores de pull-up existentes.
  for (byte i = 0; i < 6; i++) {
    pinMode(pinos[i], INPUT);
  }

  delay(1000);
  Serial.println("DIAGNOSTICO DE TENSAO - A0 A A5");
}

void loop() {
  for (byte i = 0; i < 6; i++) {
    int leitura = analogRead(pinos[i]);
    float tensao = leitura * (5.0 / 1023.0);

    Serial.print(nomes[i]);
    Serial.print(": ");
    Serial.print(tensao, 3);
    Serial.println(" V");
  }

  Serial.println("----------------------");
  delay(2000);
}
