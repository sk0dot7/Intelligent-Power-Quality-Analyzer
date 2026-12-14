<div align="center">

<!-- Animated SVG Header Banner -->
<img src="docs/images/banner.svg" alt="Intelligent Power Quality Analyzer Banner" width="100%"/>

<br/><br/>

[![MCU](https://img.shields.io/badge/MCU-ESP32%20DevKit%20V1-E7352C?style=for-the-badge&logo=espressif&logoColor=white)](https://www.espressif.com/)
[![Voltage Sensor](https://img.shields.io/badge/Sensor-ZMPT101B%20AC-009688?style=for-the-badge)](#hardware--pcb-showcase)
[![Current Sensor](https://img.shields.io/badge/CT-SCT--013--030-FF6F00?style=for-the-badge)](#hardware--pcb-showcase)
[![PCB](https://img.shields.io/badge/EDA-KiCad%20PCB-314CB0?style=for-the-badge&logo=kicad&logoColor=white)](hardware-kicad/)
[![MATLAB](https://img.shields.io/badge/GUI-MATLAB%202018-0076A8?style=for-the-badge&logo=mathworks&logoColor=white)](matlab-gui/)
[![College](https://img.shields.io/badge/REC%20Bijnor-Electrical%20Engg.-2E7D32?style=for-the-badge)](#team--supervision)

<p align="center">
  <b>A low-cost embedded and desktop instrumentation suite for real-time single-phase AC waveform capture, harmonic inspection, and power factor analytics.</b>
</p>

[Live Telemetry Demo](#-real-time-waveform--power-analytics) •
[System Architecture](#-system-architecture) •
[Signal Calibration](#-signal-conditioning--noise-suppression) •
[Hardware & PCB](#-hardware--pcb-showcase) •
[Quick Start](#-getting-started) •
[Team](#-team--supervision)

</div>

---

## 📊 Real-Time Waveform & Power Analytics

The **Intelligent Power Quality Analyzer** samples instantaneous $50\text{ Hz}$ voltage and current signals via a custom **KiCad** analog front-end, computes true-RMS and phase metrics on an **ESP32 DevKit V1**, and streams packetized frames over UART to **`IPAQmain`**—a memory-optimized **MATLAB 2018** real-time dashboard engineered to run smoothly on low-RAM laptops.

<div align="center">
  <img src="docs/images/live-waveform.gif" alt="Live 50Hz Oscilloscope and Power Triangle Animation" width="92%"/>
  <br/>
  <sub><i>Real-time dual-channel 50 Hz waveform capture alongside live Active (P), Reactive (Q), and Apparent (S) power vector computation.</i></sub>
</div>

---

## 🏗️ System Architecture

```mermaid
flowchart LR
    subgraph MAINS["AC Source and Load (230 V, 50 Hz)"]
        direction TB
        L1["100 W Resistive and Inductive Loads"]
    end

    subgraph SENSING["Galvanic Isolation and Transducers"]
        direction TB
        VS["ZMPT101B<br/>Precision Voltage Transformer"]
        CS["SCT-013-030<br/>30 A / 1 V Split-Core CT"]
    end

    subgraph PCB["Custom KiCad Signal-Conditioning PCB"]
        direction TB
        BIAS["1.65 V DC Midpoint Biasing<br/>and Anti-Aliasing RC Filter"]
    end

    subgraph MCU["ESP32 DevKit V1 (240 MHz)"]
        direction TB
        ADC["Dual-Channel 12-Bit SAR ADC"]
        DSP["Digital Filtering, Zero-Crossing<br/>and True-RMS / PF Engine"]
    end

    subgraph PC["MATLAB 2018 GUI (IPAQmain)"]
        direction TB
        UART["Ring-Buffer Serial Parser"]
        PLOT["Lightweight Real-Time Scope<br/>and PQ Metric Cards"]
    end

    L1 --> VS
    L1 --> CS
    VS --> BIAS
    CS --> BIAS
    BIAS --> ADC
    ADC --> DSP
    DSP ==>|"UART 115200 bps"| UART
    UART --> PLOT

    style MAINS fill:#1c1917,stroke:#f59e0b,color:#fef3c7
    style SENSING fill:#0f172a,stroke:#38bdf8,color:#e0f2fe
    style PCB fill:#172554,stroke:#60a5fa,color:#dbeafe
    style MCU fill:#271318,stroke:#f43f5e,color:#ffe4e6
    style PC fill:#052e16,stroke:#4ade80,color:#dcfce7
```

### Measured Power Quality Parameters

| Parameter | Symbol | Mathematical Formulation | Instrumentation Method |
| :--- | :---: | :---: | :--- |
| **True RMS Voltage** | $V_{\text{RMS}}$ | $\sqrt{\frac{1}{N}\sum_{n=0}^{N-1} v^2[n]}$ | ZMPT101B + 12-bit ADC midpoint-subtracted sum of squares |
| **True RMS Current** | $I_{\text{RMS}}$ | $\sqrt{\frac{1}{N}\sum_{n=0}^{N-1} i^2[n]}$ | SCT-013-030 + digital noise floor clamping |
| **Active Power** | $P$ | $\frac{1}{N}\sum_{n=0}^{N-1} v[n]\cdot i[n]$ | Cycle-synchronized instantaneous product integration |
| **Apparent Power** | $S$ | $V_{\text{RMS}} \times I_{\text{RMS}}$ | Product of calibrated RMS magnitudes |
| **Reactive Power** | $Q$ | $\sqrt{S^2 - P^2}$ | Orthogonal quadrature power component |
| **Power Factor** | $\text{PF}$ | $\frac{P}{S} = \cos(\phi)$ | Ratio of real to apparent power + zero-cross phase check |

---

## 📈 Signal Conditioning & Noise Suppression

Low-current measurements on split-core current transformers (`SCT-013-030`) are susceptible to high-frequency switching noise and ADC quantization jitter near zero load. By combining hardware RC filtering on our custom KiCad PCB with a digital moving-average filter and no-load deadband threshold in firmware, clean sinusoidal tracking was achieved on a $100\text{ W}$ incandescent reference load ($I_{\text{RMS}} \approx 0.435\text{ A}$).

<div align="center">
  <img src="docs/images/noise-cleanup.png" alt="SCT-013-030 Signal Filtering Comparison" width="90%"/>
</div>

---

## 🛠️ Hardware & PCB Showcase

> *Place your exported KiCad 3D board render (`pcb-3d-render.png`) and live MATLAB dashboard screenshot (`matlab-gui-preview.png`) inside `docs/images/` to display them side-by-side below.*

| Custom KiCad PCB (3D Render) | Live MATLAB Dashboard (`IPAQmain`) |
| :---: | :---: |
| <img src="docs/images/pcb-3d-render.png" alt="KiCad 3D PCB Render" width="420"/> | <img src="docs/images/matlab-gui-preview.png" alt="MATLAB IPAQmain GUI" width="420"/> |
| *Custom dual-sensor conditioning & ESP32 carrier board* | *Low-RAM real-time waveform & power quality dashboard* |

### Bill of Materials (Core Subsystems)

| Component | Specification | Function in Analyzer |
| :--- | :--- | :--- |
| **ESP32 DevKit V1** | Tensilica LX6 Dual-Core, 12-bit ADC | High-speed simultaneous sampling, RMS DSP, and UART streaming |
| **ZMPT101B Module** | $2\text{ mA} / 2\text{ mA}$ Precision PT + LM358 | Steps down $230\text{ V}$ AC mains with galvanic isolation |
| **SCT-013-030** | $30\text{ A} / 1\text{ V}$ Split-Core CT | Non-invasive clamp-on AC line current sensing |
| **Custom KiCad PCB** | 2-Layer FR-4, Voltage Divider & Filter | Establishes $1.65\text{ V}$ DC offset for unipolar ESP32 ADC input |
| **100 W Incandescent Bulb** | Purely Resistive Load ($\text{PF} \approx 1.00$) | Reference load for gain slope and phase-shift calibration |

---

## 📂 Repository Structure

```text
Intelligent-Power-Quality-Analyzer/
├── firmware/                  # ESP32 Arduino (.ino) firmware, ADC sampling & calibration
├── matlab-gui/                # IPAQmain.m, .fig layout files & lightweight serial plotter
├── hardware-kicad/            # KiCad schematic (.kicad_sch), PCB (.kicad_pcb) & Gerbers
├── docs/                      # Final project report, presentation deck & PDF schematics
│   └── images/                # Animated banner, waveform GIFs, PCB renders & GUI captures
├── .gitignore
└── README.md
```

---

## 🚀 Getting Started

<details open>
<summary><b>1. Hardware Wiring & High-Voltage Safety Protocol</b></summary>
<br/>

> **⚠️ DANGER — HIGH VOLTAGE ($230\text{ V}$ AC):** Disconnect mains power before connecting or adjusting sensor leads. Keep all primary AC terminals enclosed and insulated.

1. Clamp the **SCT-013-030** sensor around **only one** insulated conductor (Live *or* Neutral) feeding your test load.
2. Wire the **ZMPT101B** primary screw terminals in parallel across the AC mains supply.
3. Connect the **ESP32 DevKit V1** to your PC via USB and confirm a steady $\approx 1.65\text{ V}$ midpoint bias on the ADC input pins prior to energizing the AC load.
</details>

<details>
<summary><b>2. Flashing the ESP32 Firmware</b></summary>
<br/>

1. Open `firmware/` in **Arduino IDE** (with the `esp32` board manager package installed).
2. Select **DOIT ESP32 DEVKIT V1** and your active `COM` port.
3. Adjust `V_CALIB` and `I_CALIB` if needed, then click **Upload**.
</details>

<details>
<summary><b>3. Launching the MATLAB 2018 Dashboard (<code>IPAQmain</code>)</b></summary>
<br/>

1. Open **MATLAB R2018a/b** and set the current working directory to `matlab-gui/`.
2. In `IPAQmain.m`, set the `COM` port string to match your ESP32 USB-UART bridge.
3. Execute `IPAQmain` in the Command Window to launch the live oscilloscope and power analyzer.
</details>

---

## 👥 Team & Supervision

<div align="center">

**Department of Electrical Engineering — Rajkiya Engineering College (REC), Bijnor**  
*Affiliated with Dr. A.P.J. Abdul Kalam Technical University (AKTU), Lucknow*

| Student Name | University Roll No. | Role |
| :--- | :---: | :--- |
| **Shivam Sharma** | `2407350200050` | Firmware DSP, PCB Layout & MATLAB GUI Architecture |
| **Pushpendra Singh** | `2407350200041` | Hardware Integration, Sensor Interfacing & Load Testing |
| **Reetesh Kumar** | `2407350200045` | Circuit Calibration, PCB Assembly & Documentation |
| **Md. Gulfam** | `2407350200033` | Signal Validation, Testing & Project Reporting |

**Guided By:**  
**Dr. Abhishek Chauhan** & **Dr. Navneet Kumar**  
*Assistant Professors, Department of Electrical Engineering, REC Bijnor*

</div>

---

<div align="center">
  <sub>Built at REC Bijnor • Open-sourced for academic and embedded instrumentation learning.</sub>
</div>