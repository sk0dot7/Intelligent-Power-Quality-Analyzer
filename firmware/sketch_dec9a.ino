#include <Arduino.h>

// Pin Definitions (ADC1 pins)
#define SCT_PIN          32       // SCT-013-030 on GPIO 32
#define ZMPT_PIN         34       // ZMPT101B on GPIO 34

// Sampling Settings (50 Hz AC -> exact 2 cycles = 0.04 s)
#define SAMPLE_INTERVAL  500      // 500 us -> fs = 2000 Hz (40 samples/cycle)
#define NUM_SAMPLES      80       // 80 samples total

// Calibration Factors
const int NUM_TURNS   = 1;                       // Change to 5 or 10 if looping the wire
float zmptCalibration = 500.0f;                  // Adjust against multimeter
float sctCalibration  = 0.03f / NUM_TURNS;       // 30 A / 1000 mV = 0.03 A/mV

struct WaveSample {
  float timeSec;
  float voltageV;
  float currentA;
};

WaveSample waveBuffer[NUM_SAMPLES];

void captureAndSendFrame() {
  uint32_t rawZmptMv[NUM_SAMPLES];
  uint32_t rawSctMv[NUM_SAMPLES];
  double sumZmptMv = 0.0;
  double sumSctMv  = 0.0;

  // Capture 80 synchronized samples at exact 500 us intervals
  uint32_t t0 = micros();
  uint32_t nextSampleUs = t0;

  for (int i = 0; i < NUM_SAMPLES; i++) {
    while ((int32_t)(micros() - nextSampleUs) < 0) {
      // Wait for next 500 us tick
    }
    uint32_t nowUs = micros();
    waveBuffer[i].timeSec = (nowUs - t0) / 1000000.0f;

    rawZmptMv[i] = analogReadMilliVolts(ZMPT_PIN);
    rawSctMv[i]  = analogReadMilliVolts(SCT_PIN);

    sumZmptMv += rawZmptMv[i];
    sumSctMv  += rawSctMv[i];

    nextSampleUs += SAMPLE_INTERVAL;
  }

  // Remove DC bias (~1650 mV) over the exact 2-cycle window
  double zmptOffsetMv = sumZmptMv / NUM_SAMPLES;
  double sctOffsetMv  = sumSctMv  / NUM_SAMPLES;

  for (int i = 0; i < NUM_SAMPLES; i++) {
    waveBuffer[i].voltageV = (float)(((rawZmptMv[i] - zmptOffsetMv) / 1000.0) * zmptCalibration);
    waveBuffer[i].currentA = (float)((rawSctMv[i] - sctOffsetMv) * sctCalibration);
  }

  // Transmit framed CSV packet for MATLAB
  Serial.println("START");
  for (int i = 0; i < NUM_SAMPLES; i++) {
    Serial.printf("%.6f,%.2f,%.3f\n",
                  waveBuffer[i].timeSec,
                  waveBuffer[i].voltageV,
                  waveBuffer[i].currentA);
  }
  Serial.println("END");
}

void setup() {
  Serial.begin(115200);
  analogReadResolution(12);       // 12-bit ADC (0-4095)
  analogSetAttenuation(ADC_11db); // Full 0-3.3 V range
  delay(1000);
}

void loop() {
  captureAndSendFrame();
  delay(250); // ~2-3 frames per second
}