
const byte PINO_MEDICAO = A3;

void setup() {
  Serial.begin(115200);
  analogReference(DEFAULT);
  delay(1000);

  Serial.println("MEDICAO DE TENSAO - BYTEZILOG");
}

void loop() {
  int leitura = analogRead(PINO_MEDICAO);
  float tensao = leitura * (5.0 / 1023.0);

  Serial.print("Leitura ADC: ");
  Serial.print(leitura);

  Serial.print(" | Tensao: ");
  Serial.print(tensao, 3);
  Serial.println(" V");

  delay(1000);
}
