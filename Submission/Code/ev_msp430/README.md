# ev_msp430: EV controller firmware for the MSP430G2553 LaunchPad

## 1. What this is

This is the firmware (an Energia-style sketch) for the first prototype of my EV master control unit. It runs on the MSP430G2553 LaunchPad with the application board. It reads the joystick, switches, light sensor (LDR) and temperature sensor (LM35). It drives the indicators, headlight, brake light and motor. It also reads the motor current of the Feedback 33-100 DC servo rig, and its speed in two ways: from the optical sensor on the brake disc and from the tachogenerator. Every 500 ms it sends all the readings to the PC as one comma-separated line (the transmit array). The Processing dashboard reads that line, shows it and logs it.

**The board is the MSP-EXP430G2ET LaunchPad.** It has the eZ-FET debugger on the USB side, and its regulator gives the MSP430 **3.3 V** (TI user's guide SLAU772, §2.3.1). VCC on this board was measured at 3290 mV (section 3). Everything in this file is for this board. The older MSP-EXP430G2 Rev 1.5 is different: it runs the MSP430 at 3.6 V, so there `VCC_MV` would be 3600, and its jumpers and parts have other names.

The sketch is a small port of the original firmware. Each line that changed is marked `CHANGE n` in a comment, or sits inside a block whose opening line is marked, so you can find it and explain it (the exact rule is at the top of CHANGES.md).

| File | What it is |
|---|---|
| [`../../../archive/firmware.cpp`](../../../archive/firmware.cpp) | The original firmware. It works on the board. Left unchanged as a reference. |
| [`ev_msp430.ino`](ev_msp430.ino) | The new firmware (an Energia sketch, built with PlatformIO, section 2). |
| [`platformio.ini`](platformio.ini) | Build and upload settings: `pio run -t upload` in this folder flashes the board. |
| [`CHANGES.md`](CHANGES.md) | What each `CHANGE n` does and why, one section per change. |
| [`../MSP430_Dashboard`](../MSP430_Dashboard/) | The Processing dashboard for this firmware. It reads the serial line and logs it to a CSV file. |

**Formatting (5 Nov).** On 5 Nov the whole sketch was formatted to a compact style, as asked. Only spaces and blank lines changed: the blank line after every statement is gone (blank lines now only separate blocks), trailing spaces are gone, and there is one space before and after every `//`. The aligned comments in the transmit array kept their alignment. Indents are still 2 spaces. The file went from 218 to 135 lines (before CHANGE 11 was added). Proof that nothing else changed: the built `firmware.hex` was byte-identical before and after (`cmp` found no difference), the code is identical once spaces are removed, and every comment says the same words. `firmware.cpp` was not touched.

The twelve changes in one line each (details in [CHANGES.md](CHANGES.md)):

1. Gears removed. S1 and S3 pins reused.
2. Pull-up loop now covers pins 11 to 13 only. P2.2 is a plain input.
3. Speed sensor: interrupt counts pulses on P2.2, rpm worked out every 500 ms.
4. Joystick centre button moved from `analogRead(A3)` to `digitalRead(P2_3)`.
5. Rig motor current read on A3 (P1.3).
6. `VCC_MV` constant (3290, measured). Temperature sent as whole tenths of a degree, worked out with integer maths. This is a tidy-up, not a bug fix: the old 0.322 factor was already right for this 3.3 V board.
7. Motor duty mapped to 0-255 (bug fix).
8. Brake light mapped to 0-255, brighter with more brake (bug fix).
9. `analogWrite` only when the value changes.
10. Transmit array: one CSV line every 500 ms replaces the old prints.
11. Rig tachogenerator read on A1 (P1.1, the unused UART receive pin) and sent as mV and rpm. The line now has 14 values.
12. (3 Dec) Joystick centre button read on P1.3 again (`analogRead(A3) < 512`), because the application board keeps SEL on P1.3 and S3 on P2.3. Replaces 4 and the current reading of 5; field 11 is sent as 0.

## 2. Flashing (PlatformIO, no Energia needed)

Energia is not needed. The folder has its own [`platformio.ini`](platformio.ini), and PlatformIO's `arduino` framework for the MSP430 *is* the Energia core, so the sketch is built exactly as Energia would build it. This is how the board was flashed on 4 and 5 Nov.

**One-time setup**

1. Install PlatformIO Core (on the Mac used: `brew install platformio`).
2. Apple Silicon Macs only: TI's DSLite upload tool is an Intel (x86_64) program, so Rosetta must be installed (it already was).

**Every time**

1. Plug in the LaunchPad.
2. In a terminal, go to the `ev_msp430` folder and run:
   ```
   pio run -t upload
   ```
   The first run downloads the MSP430 compiler and DSLite, which takes a few minutes. It ends with `Success`. The build uses RAM 144 of 512 bytes and flash 5122 of 16384 bytes (4978 before CHANGE 11), with no warnings from the sketch. (A first full build also shows one warning from the Energia core's own `atof.c`; that is not our code.)
3. To watch the serial lines, run:
   ```
   pio device monitor -p /dev/cu.usbmodem2103
   ```
   The speed (9600 baud) comes from `monitor_speed` in `platformio.ini`. Press Ctrl+C to stop. After a reset you get about 2 s of silence (the Energia core checks for a 32 kHz crystal at start-up), then one line every 500 ms.
4. **Stop the monitor before you start the dashboard.** Only one program can open the serial port at a time.

**Which port.** The G2ET's eZ-FET gives two ports. On the Mac used on 4 Nov they were `/dev/cu.usbmodem2101` (the debugger) and `/dev/cu.usbmodem2103` (the backchannel UART, the one the firmware talks on). Run `pio device list` to see yours. In the dashboard, press P to move to the next port if the status bar says NO DATA.

**UART jumpers.** The firmware sends with the G2553's hardware UART on P1.2 (TX). It never reads anything from the PC. On the G2ET the UART pins go through the J101 isolation jumper block. The TXD jumper must stay fitted and horizontal (hardware UART), as it was on 4 and 5 Nov. **Remove the RXD jumper** (P1.1): since CHANGE 11, P1.1 is the tachogenerator input. With RXD fitted, the eZ-FET's own UART output drives P1.1 high, and the tacho fields read full scale (section 8, 5 Nov). Pull it off with the USB unplugged.

**What `platformio.ini` says, line by line**

- `src_dir = .` builds `ev_msp430.ino` straight from this folder, so no `src/` folder is needed.
- `platform = timsp430`, `board = lpmsp430g2553`, `framework = arduino`: the MSP430G2553 at 16 MHz with the Energia core. Its pin map is the same as the G2ET's, so `P1_6`, `P2_2`, `A3` and so on mean the same pins.
- `platform_packages = platformio/tool-dslite` makes PlatformIO download TI's DSLite tool.
- `upload_protocol = custom` and `upload_command` upload with DSLite. `-c` gives it the target file for a G2ET with a G2553 (`.ccxml`), and `-f "$SOURCE"` is the firmware PlatformIO just built. The stock upload method (`mspdebug rf2500`) does not work with the G2ET's eZ-FET, and `mspdebug ezfet` also failed (it timed out).
- `monitor_speed = 9600` matches `Serial.begin(9600)`.

**If you later use Energia instead.** Open `ev_msp430.ino` (the folder name already matches), pick Tools > Board **MSP-EXP430G2ET w/ MSP430G2553** and the backchannel port, and upload. Energia's online Boards Manager downloads no longer work ("AccessDenied"), so it would have to be a full Energia install that already has the MSP430 boards.

## 3. Before you power anything

Four constants at the top of `ev_msp430.ino` hold numbers about the hardware: `VCC_MV`, `SLOTS`, `TACHO_DIV` and `TACHO_MV_PER_1000RPM`.

**`VCC_MV` (CHANGE 6).** This is the ADC full scale in millivolts. `analogReference(DEFAULT)` uses VCC as the full scale. On this board VCC comes from a 3.3 V regulator (SLAU772, §2.3.1). It is already set:

```cpp
#define VCC_MV 3290
```

3290 mV was measured on 4 Nov by the MSP430 itself, using its internal 2.5 V reference. 11 readings gave 3289 to 3292 mV. You do not have to change it. To repeat the measurement, make a new folder (for example `vcc_test`) with a copy of `platformio.ini` and this small test sketch saved as `vcc_test.ino`. Run `pio run -t upload` and then `pio device monitor -p /dev/cu.usbmodem2103` in that folder and read the numbers. Afterwards run `pio run -t upload` in `ev_msp430` again to put the real firmware back:

```cpp
void setup() {
  Serial.begin(9600);
  analogReference(INTERNAL2V5);           // ADC full scale = the chip's own 2.5 V reference
}

void loop() {
  long sum = 0;
  for (int i = 0; i < 16; i++) {
    sum += analogRead(128 + 11);          // ADC channel 11 = VCC / 2, inside the chip
  }
  long raw = sum / 16;                    // average of 16 readings
  Serial.println(raw * 2 * 2500 / 1023);  // VCC in mV
  delay(500);
}
```

How it works:

- You cannot measure VCC against VCC. It would always read full scale. So the ADC is switched to the chip's own 2.5 V reference.
- VCC (about 3.29 V) is above 2.5 V, so it cannot be read directly. ADC channel 11 is half of VCC (about 1.645 V), which fits. In Energia, `analogRead(128 + 11)` reads channel 11.
- 16 readings are averaged to smooth out noise.
- `raw * 2500 / 1023` turns counts into millivolts of the half. `* 2` gives the full VCC. Example: raw 673 gives 673 × 2 × 2500 / 1023 = 3289 mV.
- Cross-check: the same channel read against VCC (`DEFAULT`) gave 511, which is half scale, as it should be.

The internal reference has its own tolerance, so a multimeter check across VCC and GND is worthwhile but not required. 3290 mV agrees with the 3.3 V regulator within 0.3 %.

**`SLOTS` (CHANGE 3).** This is the number of marks per revolution on one track of the rig's disc. It is set to 8:

```cpp
#define SLOTS 8
```

- The disc is the silver brake disc on the motor shaft, with black marks on two tracks (section 5a).
- 8 comes from the Feedback 33-002 manual. It says the optical outputs are "0-5V square waves at 8 cycles per revolution".
- Confirm it in the lab by counting (section 9). Turn the disc slowly by hand through one full turn and count the pulses on one track (or count the black marks on that track). If you get a different number, change `SLOTS` and reflash.
- One pulse in the 500 ms window is worth 60000 / (8 × 500) = **15 rpm**. That is the step size of the optical rpm field.
- The home speed self-test (section 7a) uses 8 too. Its expected number is worked out for 8.

**`TACHO_DIV` (CHANGE 11).** This is the tacho divider's scale factor, written × 10 so it stays a whole number:

```cpp
#define TACHO_DIV 43
```

- The tacho network is 33k on top and 10k to GND (section 5e). The pin sees 10 / (33 + 10) = 0.233 of the tacho voltage.
- So rig volts = pin volts × 43 / 10 = pin volts × 4.3.
- The firmware works out `tachoMv = (long)tachoRaw * VCC_MV * TACHO_DIV / 10230`. That is `tachoRaw × VCC_MV / 1023` (pin mV) × 43 / 10. Putting the two divisions together gives the 10230.
- The largest product is 1023 × 3290 × 43 = 144,723,810. That is too big for a 16-bit `int` but fits easily in a 32-bit `long` (largest about 2.1 billion).
- One count is 3290 × 43 / 10230 = 13.8 mV at the rig. Full scale (raw 1023) is 3.29 V × 4.3 = 14.1 V (14,147 mV).
- Only change it if you change the resistors. For other values it is 10 × (top + bottom) / bottom.

**`TACHO_MV_PER_1000RPM` (CHANGE 11).** This is how many mV the tachogenerator gives per 1000 rpm:

```cpp
#define TACHO_MV_PER_1000RPM 2500
```

- 2500 comes from the Feedback 33-002 manual: "nominal 2.5V/1000 r/min".
- The firmware works out `tachoRpm = tachoMv * 1000 / TACHO_MV_PER_1000RPM`. Example: 5000 mV × 1000 / 2500 = 2000 rpm.
- At 2500, one count (13.8 mV) is 13.8 / 2.5 = about **5.5 rpm**.
- The other official manual (33-033) says "approximately 0.35V per 1000 r/min", through a different workboard. The two manuals disagree, so **calibrate it in the lab** against the handheld tachometer (section 9):
  1. Run the motor at a steady speed.
  2. Read the handheld tachometer on the motor shaft or the brake disc (not the output shaft, which turns 32 times slower).
  3. Read field 12 (`tachoMv`) at the same time.
  4. Work out `TACHO_MV_PER_1000RPM = tachoMv × 1000 / handheld rpm`. Example (made-up numbers): 4800 mV at 2000 rpm gives 4800 × 1000 / 2000 = 2400.
  5. Repeat at 2-3 speeds. If they agree, use the average. Put it in the sketch and reflash.
- Field 12 (`tachoMv`) does not use this constant. So logged mV values stay valid, and old logs can be re-scaled to rpm afterwards with the calibrated number.

**Application-board wiring changes.** Do these with the power off.

- Remove the S1 wire from P2.2. S1 would short the speed input to GND and make false edges.
- Move the joystick centre (SEL) wire from P1.3 to P2.3, and remove the S3 wire from P2.3. Otherwise S3 would also read as the joystick button (see CHANGES.md, Hardware changes).

**LaunchPad jumper changes** (SLAU772 schematic). Pull these jumpers off the LaunchPad:

- **J7 (P1.6, red LED D2).** The LED would take some of the TIP121 base current.
- **J6 (P1.0, green LED D1).** In dim light the LDR node rises above 2 V (it read about 2.3 V on 4 Nov), where the LED can conduct and load the light-sensor divider.
- **All three J8 jumpers (RGB LED D3).** P2.1 (red): the LED would light with the left indicator and draw extra current. P2.3 (green) and P2.5 (blue): the LED loads the weak internal pull-up of the switch input, so the "high" level becomes marginal.
- **The RXD jumper on J101 (P1.1).** P1.1 is now the tacho input (CHANGE 11). With RXD fitted, the eZ-FET drives P1.1 high and the tacho reads full scale. **Keep the TXD jumper**: the board still sends on P1.2.

**Check R6 on P1.3** before you rely on the current reading (section 5b).

## 4. Pin map

All 16 I/O pins are used. The four pins that changed job are in **bold**.

| Pin | Energia name | Function | Direction | Notes |
|---|---|---|---|---|
| P1.0 | `P1_0` / `A0` (pin 2) | Light sensor (LDR) | Analogue in | Remove jumper J6 (LED D1). In dim light the LDR node rises above 2 V, where the LED can conduct. The 220 threshold is about 0.71 V. |
| **P1.1** | **`P1_1` / `A1` (pin 3)** | **Rig tachogenerator (was UART RX, never used)** | **Analogue in** | Through the 33k/10k network (section 5e). `pinMode(P1_1, INPUT)` in `setup()` takes it off the UART. The UART receive is no longer used. Remove the RXD jumper on J101; keep TXD. |
| P1.2 | `P1_2` (pin 4) | UART TX | Out | Serial to the PC. Still works with RXD removed. Shares timer channel TA0.1, so never `analogWrite` it. |
| **P1.3** | **`A3` (pin 5)** | **Joystick centre button (change 12; changes 4 and 5 had made it the rig current)** | **Analogue in** | `analogRead(A3) < 512` = pressed. R6 (47k pull-up) holds it high when released. The LaunchPad's own P1.3 button (S1 on the G2ET) reads as the joystick button too. |
| P1.4 | `A4` (pin 6) | Joystick up/down | Analogue in | 550/500 motor and brake thresholds. |
| P1.5 | `A5` (pin 7) | Joystick left/right | Analogue in | Sent only. |
| P1.6 | `P1_6` (pin 14) | Motor PWM to TIP121 base | Out, PWM (TA0.1) | About 490 Hz. Remove jumper J7 (LED D2). |
| P1.7 | `A7` (pin 15) | LM35 temperature | Analogue in | 10 mV per degree. |
| P2.0 | `P2_0` (pin 8) | Right indicator light | Out | |
| P2.1 | `P2_1` (pin 9) | Left indicator light | Out | Remove the J8 jumper for the RGB red. |
| **P2.2** | **`P2_2` (pin 10)** | **Rig speed pulses (was S1)** | **In, no pull-up, interrupt on falling edge** | Through the 15k/27k divider, or a 10k pull-up to VCC if the sensor output is open collector. See section 5a. On the G2ET it only goes to header J1 pin 10 (I2C SDA; the I2C pull-ups R1/R2 are not fitted). |
| **P2.3** | **`P2_3` (pin 11)** | **Switch S3, not read (change 12)** | **In, pull-up** | Gears left out. Remove the J8 jumper for the RGB green. |
| P2.4 | `P2_4` (pin 12) | Switch S4, left indicator | In, pull-up | LOW = pressed. |
| P2.5 | `P2_5` (pin 13) | Switch S2, right indicator | In, pull-up | Application-board S2, not a LaunchPad button. Remove the J8 jumper for the RGB blue. |
| P2.6 | `P2_6` (pin 19) | Brake light PWM | Out, PWM (TA0.1) | Crystal input pin (XIN). Same timer channel as P1.6. |
| P2.7 | `P2_7` (pin 18) | Headlight | Out | Crystal output pin (XOUT). The G2ET's crystal is not connected by default (SLAU772, §2.5), but the chip still starts these two pins in crystal mode. `pinMode(HL, OUTPUT)` frees P2.6 for PWM, so keep it. |

**Why the tacho went on P1.1.** All 16 pins were already in use. Only P1.x pins have ADC inputs. The firmware only sends (on P1.2) and never reads from the PC, so the receive pin P1.1 (A1) was the one analogue pin doing nothing useful. Taking a pin from current sense (A3) would lose a rig measurement, and steering, throttle, light and temperature are brief outcomes.

**How P1.1 leaves the UART.** `Serial.begin(9600)` sets P1.1 and P1.2 to their UART function. `pinMode(P1_1, INPUT)` runs after it. Energia's `pinMode` clears the two function-select bits for that pin (P1SEL and P1SEL2, in `wiring_digital.c`), so P1.1 becomes a plain pin and the UART receive is cut off from it. P1.2 keeps its UART function, so sending still works. `analogRead(A1)` then reads the pin.

## 5. Wiring for the rig

The MSP430 pins are not 5 V tolerant. The absolute maximum on any pin is VCC + 0.3 V (3.59 V at the measured 3.29 V), and the internal protection diodes are rated for 2 mA (SLAS735). The rig has ±15 V rails, so a rig output could be bipolar or above 5 V. **Never wire a rig output straight to a pin.** Build and test all three input networks (speed, current, tacho) at home before Thursday.

**Never wire anything with the power on.** Connect the 24 V supply negative, the rig 0 V and the LaunchPad GND together at one point (the star ground at the TIP121 emitter).

### 5a. Speed input (P2.2)

**Which shaft is measured.** The silver disc with the black marks in the photos is the rig's **brake disc** (the eddy-current brake magnet sits over its edge). It is on the **motor shaft**. The Feedback 33-002 manual says the motor turns the brake disc and the tachogenerator directly, and turns the output shaft through a 32:1 reduction. So all three speed readings are **motor-shaft speed**:

- the optical rpm (field 10, from this input),
- the tacho rpm (field 13, section 5e),
- the handheld tachometer.

Output-shaft speed = motor speed ÷ 32. **Point the handheld tachometer at the motor shaft or the brake disc**, never at the output shaft, or it reads 32 times low.

#### Understanding the Feedback 33-100 optical sensor

**What the photos show.** The photos are in the folder `Photos/feedback 33-100 rig/` (at the project root, next to `ev-controller/`), files `IMG_4115.JPG` to `IMG_4121.JPG`.

- A small green PCB marked "FEEDBACK 33-100" with two reflective sensors, D1 and D2 (`IMG_4115`, `IMG_4119`, `IMG_4120`). They sit at different radii, over two tracks of black marks on the brake disc.
- A second PCB behind it, on red spacers, with solder pads marked SK1, SK2, SK4, SK8 and SK9. A black wire loops between the two boards (`IMG_4116`, `IMG_4117`, `IMG_4118`).
- A cable: brown, red and orange wires go into a 4-way white plug, and a black wire has heat-shrink over its end (`IMG_4121`). It was probably re-terminated for students.

**What the manual says** (Feedback 33-002 manual, appendix B):

- The optical tracks give "two-phase, 0-5V square waves at 8 cycles per revolution". That is where `SLOTS 8` comes from.
- These come out on the rig's 34-way socket: pin 8 (0°) and pin 7 (90°). "All digital outputs, pins 1-9 are 0/+5V from trigger circuits". 0 V is pin 21.
- Pin 9 is an index pulse, once per output-shaft revolution. It is not used.
- For clockwise rotation the 90° track lags the 0° track. That is how the rig can tell direction. Only one track is needed for speed. The second one only gives direction, which the firmware does not use.

**What is not known (unconfirmed).**

- The cable comes straight off the sensor board, not from the 34-way socket. It is **not known** whether it carries the clean 0-5 V trigger outputs or the raw sensor signals.
- Probable wire functions, **not confirmed**: red = + supply, black = 0 V, brown and orange = the two outputs. Do not wire it to the LaunchPad on this guess.
- Nothing is known about the boards' pinout beyond what the photos show.

**Identify the wires with a meter.** Rig off, cable unplugged from everything.

1. **Diode test** every pair of wires, both ways round. The LED inside a reflective sensor shows about 1.0-1.3 V one way only. That shows which wires feed the LEDs.
2. **Power it.** Bench supply at 5 V with the current limit at 30 mA. Red to +, black to −. If the current settles at a steady value below the limit, the LED resistors are on the board. If the supply hits its 30 mA limit, there is no resistor: switch off and add 220 Ω in series with the red wire (about 17 mA for an LED that drops 1.2 V at 5 V).
   - **Phone-camera check.** The sensor LEDs (D1, D2) are infrared, so your eye cannot see them. Look at them through a phone's front camera while powered: a lit LED shows a faint purple glow. No glow means red is not the LED supply, or the LEDs are damaged. (If the board has no LED resistors, 5 V straight on red could burn them out. That is why this step uses a current-limited supply.)
3. **Check brown.** Keep only the supply connected. Put the meter between brown and black and turn the disc slowly by hand. There are three possible output types.
   - It swings between about 0 V and 5 V on its own: it is a **driven output**. Use the 15k/27k divider (option A).
   - It stays near 0 V, or floats: the output can only pull one way, so it shows nothing until a resistor is fitted. Try a 10 kΩ load, one way at a time:
     - **10 kΩ from brown to black (GND), a pull-down.** If brown now rises to about 3-5 V each time silver passes, and falls back on the black marks, it is an **emitter-follower output** (it can only pull **up**, towards the + supply). Use the 15k/27k divider with no pull-up (option C).
     - **10 kΩ from brown to red (+ supply), a pull-up.** If brown now sits high and drops to near 0 V as the disc turns, it is an **open-collector output** (it can only pull **low**). Use a 10k pull-up to the LaunchPad 3.3 V, straight to P2.2, with no divider (option B).
     - Still nothing either way: brown is not a sensor output. Try orange.
4. **Check orange** against black the same way.
5. **Count the swings in one full turn** of the disc. That is `SLOTS`. Expect 8.

**Never wire an unidentified output straight to P2.2.** A driven or emitter-follower output can reach about 5 V. That is above the 3.59 V limit. Meter it first, then wire it through the network for its type.

Write the results in the lab table (section 9). Use one output only, either one.

**Option A: driven 0-5 V output → 15k/27k divider.** The sensor still needs its supply (the bench 5 V from step 2). Powering the sensor from the bench 5 V is our choice, not from the manual; keep the 30 mA current limit set. Its negative joins the star ground.

```
 Bench 5 V + ──[220R if step 2 found no resistor]── red (sensor +, check first)

 output (brown or orange) ──[15k]──┬────────── P2.2 (pin 10)
                                   │
                                 [27k]
                                   │
 black (sensor 0 V) ───────────────┴────────── LaunchPad GND (star ground) + bench 5 V −
```

The maths:

- Node voltage = Vin × 27k / (15k + 27k) = Vin × 0.643.
- 5.0 V in gives 3.21 V. 5.5 V in gives 3.54 V.
- The input thresholds scale with VCC (SLAS735: VIT+ is 0.45 to 0.75 × VCC). At 3.29 V the worst-case "high" threshold (VIT+ max) is 0.75 × 3.29 = 2.47 V. 3.21 V clears it by 0.74 V.
- Both stay under the absolute maximum of 3.59 V, but 5.5 V in leaves only 0.05 V of margin. If the lab shows a high level above 5 V, use 18k on top instead of 15k: 5.5 V then gives 3.30 V, and 5.0 V still gives 3.00 V, well above 2.47 V.
- The Thevenin resistance is about 9.6k, so the internal diodes keep the current under 2 mA up to about 36 V in. No extra clamp is needed.
- 10k/18k gives the same ratio. Do not use 10k/20k: 5.0 V in gives 3.33 V, already above VCC (3.29 V), and it reaches the 3.59 V limit at only 5.39 V in.
- Add 1 nF from P2.2 to GND only if the scope shows noise.

**Never use `INPUT_PULLUP` on P2.2.** The internal pull-up is 20-50k. With the divider it lifts "low" to about 1.07 V. That is above the guaranteed "low" threshold (VIT- min = 0.25 × 3.29 = 0.82 V), so edges can be missed. This is why the pull-up loop now starts at pin 11 and P2.2 gets `pinMode(SPEED_IN, INPUT)` (CHANGE 2).

**Until the divider is fitted, P2.2 floats.** With no pull-up and no 27k to GND, the pin picks up noise. On 4 Nov the rpm field showed stray values of 120-1440 while the joystick was moved. Ignore rpm until the 27k is in place; it holds the pin low.

**Option B: open-collector output → 10k pull-up.** If step 3 showed an output that pulls low but never drives high, do not use the divider. Use a 10k pull-up from P2.2 to LaunchPad VCC instead. The high level is then VCC (3.29 V), so no divider is needed.

```
 Bench 5 V + ──[220R if step 2 found no resistor]── red (sensor +, check first)

 LaunchPad VCC ──[10k]──┬─────────── P2.2 (pin 10)
                        │
 output (brown/orange) ─┘
 black (sensor 0 V) ──────────────── LaunchPad GND (star ground) + bench 5 V −
```

With the pull-up fitted, turn the disc slowly and meter the low level of the swing at P2.2. It must be below 0.82 V (the worst-case "low" threshold, VIT− min = 0.25 × 3.29 V).

**Option C: emitter-follower output → 15k/27k divider, no pull-up.** Use this if step 3 showed an output that only rises when a 10 kΩ pull-down is fitted. Inside the sensor, the phototransistor's collector is tied to the + supply and the output wire is its emitter. When the sensor sees silver, the transistor turns on and pulls the output **up** towards the + supply. On a black mark it turns off, and nothing pulls the output down. So it needs a resistor to GND.

```
 Bench 5 V + ──[220R if step 2 found no resistor]── red (sensor +, check first)

 output (brown or orange) ──[15k]──┬────────── P2.2 (pin 10)
                                   │
                                 [27k]   <- pull-down AND bottom of the divider
                                   │
 black (sensor 0 V) ───────────────┴────────── LaunchPad GND (star ground) + bench 5 V −
```

- **The 27k does two jobs.** It is the pull-down: on a black mark it holds P2.2 low (the output sees 42k to GND in total, 15k + 27k). It is also the bottom of the divider: on silver it keeps P2.2 under the 3.59 V limit. The ratio is the same as option A (× 0.643), but option A's margin assumes a 5.0 V high. This type may only rise to about 3-5 V.
- **Check the high level.** With the 15k/27k fitted, turn the disc slowly and meter P2.2 to GND on silver. It must be above 2.47 V (VIT+ max = 0.75 × 3.29 V). That needs at least about 3.85 V on brown (2.47 / 0.643). A 3.0 V high gives only 1.93 V at P2.2, so the pin may never read 1 and no edges are counted.
  - If brown only reaches about 3-3.8 V, use 10k on top instead of 15k (ratio 0.73). 3.5 V in then gives 2.55 V. But 5.0 V in gives 3.65 V, over the 3.59 V limit, so only do this if brown never goes above about 4.9 V.
  - Write the high level in the lab table either way. Until it is above 2.47 V at P2.2, do not rely on the rpm field.
- **No pull-up.** Do not use option B's 10k pull-up to 3.3 V for this type. With the transistor off, the pull-up holds the pin high. With it on, the output also pulls up. So P2.2 reads 1 all the time and the signal is hidden. P2.2 stayed at 1 in test B on 5 Nov (section 8, "Rig session, 5 Nov 2026"). That fits this type, but the output type is **not confirmed** yet.

**Option D (preferred if it is available): the rig's 34-way socket.** These are the clean 0/+5 V trigger outputs the manual describes, so they are driven outputs and option A's divider is right. The rig's own circuits drive them, so the cut sensor cable and the bench supply are not needed. The same socket also gives the tacho (section 5e). **Ask the technician for a 34-way breakout.**

```
 34-way pin 8 (0°, or pin 7, 90°) ──[15k]──┬────────── P2.2 (pin 10)
                                           │
                                         [27k]
                                           │
 34-way pin 21 (0 V) ──────────────────────┴────────── LaunchPad GND (star ground)

 34-way pin 32 (or 31) ── 33k/10k tacho network (section 5e) ── P1.1 (pin 3)
```

### 5b. Current input (P1.3 / A3)

The rig gives 1 V per amp of motor current.

```
 Rig I out (1 V/A) ──[10k]──┬── node A ──[1k]──┬──────────────── P1.3 / A3 (pin 5)
                            │                  │      │
                          [10k]              10 µF   BAT54S clamp:
                            │                  │       diode from P1.3 up to VCC
                            │                  │       diode from GND up to P1.3
 Rig 0 V ───────────────────┴──────────────────┴──────────────── LaunchPad GND
```

BAT54S (SOT-23): pin 3 (the common pin, alone on one side of the package) to P1.3, pin 2 (cathode) to VCC, pin 1 (anode) to GND. On a SOT-23 breakout/DIP adapter, follow the pin numbers printed on the board: the middle pin of the row is pin 2, NOT the common pin. Check against the datasheet. Alternatively, use two through-hole BAT85: one with its cathode (band) to VCC and its anode to P1.3, and one with its cathode (band) to P1.3 and its anode to GND. If the 10 µF is electrolytic, + goes to P1.3.

The maths:

- Divider ratio k = 10k / (10k + 10k) = 0.5. The pin sees half the rig voltage.
- Pin mV = raw × VCC_MV / 1023.
- Rig mV = 2 × pin mV. At 1 V/A, mV = mA.
- So `currentmA = (long)currentRaw * VCC_MV * 2 / 1023` (CHANGE 5).
- With VCC_MV = 3290: 6580 / 1023 = **6.43 mA per count**. Full scale (raw 1023) is **6.58 A** (6.58 V at the rig output, 3.29 V at the pin).
- The maths is done in `long` because `int` is 16-bit on the MSP430 (largest value 32,767). `1023 * 3290` is 3,365,670, far beyond 32,767, so it would wrap. The full product 1023 × 3290 × 2 = 6,731,340 fits easily in a 32-bit `long` (largest about 2.1 billion).
- The network survives about ±30 V in, within the 2 mA diode rating.

These numbers assume R6 has been removed (see below).

**Why the 10 µF.** The motor is driven with about 490 Hz PWM, so the current signal will probably ripple at 490 Hz. One `analogRead` takes a snapshot of a single instant. The filter averages it:

- Source resistance = (10k ∥ 10k) + 1k = 5k + 1k = 6k.
- Time constant = 6k × 10 µF = **60 ms**. That is far longer than the 2.04 ms PWM period.
- Ripple is about ±2 counts for a 3 A chopped signal, up to about ±4 counts at full scale (6.58 A).
- It settles in about 0.3 s, which is fine for one line every 500 ms.
- 100 nF is not enough. 1 µF gives about ±20 counts at 3 A (±43 at full scale).

**R6 is fitted on this LaunchPad.** In the SLAU772 schematic ("Pushbuttons"), P1.3 has R6, a 47.0 kΩ pull-up to 3.3 V, and it is fitted. C12 (1000 pF) is not fitted. On the G2ET the P1.3 button is called S1 (S2 is the reset button). The pull-up adds an offset and lowers the gain:

- The pin sees the network's 6k source on one side and 47k to VCC on the other.
- Pin voltage = 0.887 × (Vrig / 2) + 0.3725 V. The 0.887 is 47k / (47k + 6k). The 0.3725 V is 3.29 V × 6k / (47k + 6k).
- At 0 A the pin sits at 0.37 V. That is raw about 116, so the firmware reports about **746 mA** with no current flowing.
- The slope reads 11 % low (gain 0.887). Full scale is still 6.58 A.
- Bench evidence (4 Nov): with the joystick SEL wire still on P1.3 and nothing pressing it, A3 read 1021-1023 (field 11 about 6573 mA). The pull-up holds the pin high.

Fix it in one of two ways:

1. **Remove R6** (preferred). It is a small 0603 resistor next to the P1.3 button. The button is not used, so nothing is lost.
2. **Keep R6 and calibrate** in the lab with two points (0 A and a known current): true mA = (reported mA − offset) / 0.887. Measure the 0 A offset in the lab rather than trusting 746.

**Never press the LaunchPad's P1.3 button (S1) once the current network is connected.** It shorts the signal to GND. The 10 µF empties through the button in a brief, harmless pulse. After that, only (rig voltage / 2) / 6k flows, about 0.55 mA at full scale, so nothing is damaged. But the reading drops to 0.

**Naming trap.** Application-board **S2** is on **P2.5** and switches the right indicator. The LaunchPad's own P1.3 button is **S1** on the G2ET, and it is on the current input. Application-board **S1** was on **P2.2** and its wire is removed. They are all different buttons.

**Firmware rule.** Never call `pinMode` on P1.3, and never give it a pull-up. The internal pull-up (20-50k) would add up to about 0.76 V of offset. The firmware only calls `analogRead(A3)`.

### 5c. Motor drive (TIP121, low side, 24 V)

**First:** make sure the rig's own amplifier is disconnected from the motor armature before you connect the TIP121.

```
 +24 V ──────────────┬──────────────────┐
                     │                  │ cathode
                   (MOTOR)            1N5822
                     │                  │ anode
          motor − ───┴──────────────────┘
                     │
                     │ C
 P1.6 (pin 14) ──[470R]──── B  TIP121  (on a heatsink)
                     │ E
                     │
               star ground ──┬── 24 V supply −
                             ├── rig 0 V
                             └── LaunchPad GND
```

Parts:

- **470 Ω base resistor.** It replaces the 1 kΩ fitted now: 1 kΩ → 470 Ω, before the rig. Do not go below 390 Ω.
- **1N5822** (3 A, 40 V Schottky) across the motor, cathode to +24 V. A 1N4001 is only fine if the measured motor current is under 1 A.
- **Heatsink** on the TIP121. Its free-air rating is only 2 W.
- No base pull-down is needed. The TIP121's internal 8k base-emitter resistor holds it off.
- **Remove jumper J7 for P1.6** (LED D2), or the LED takes part of the base current.

Base current maths:

- IB = (VCC − VBE) / 470 Ω. VBE(on) is about 1.3 V at light load. The TIP120-series datasheet maximum is 2.5 V at IC = 3 A.
- That gives IB ≈ (3.29 − 1.3)/470 ≈ **4.2 mA** at most, falling to about (3.29 − 2.5)/470 ≈ **1.7 mA** at 3 A.
- The pin's own output drop (VOH is about VCC − 0.3 V near 6 mA) lowers the top figure to about 3.6 mA.
- Either way it is under the 6 mA per-pin limit. Even 390 Ω gives at most (3.29 − 1.3)/390 ≈ 5.1 mA.

Why not keep the 1 kΩ fitted now (P1.6 → 1 kΩ → base):

- IB = (3.29 − 1.3) / 1k ≈ 2.0 mA at light load. About 0.08 mA of that goes into the internal 8k resistor, leaving about 1.9 mA.
- The pin's own output drop (up to about 0.3 V) lowers the top figure to about (3.29 − 0.3 − 1.3)/1k ≈ 1.7 mA.
- At 3 A, VBE rises to 2.5 V: IB = (3.29 − 2.5) / 1k ≈ 0.79 mA, about 0.71 mA after the internal 8k.
- The minimum gain of 1000 does not show saturation. The datasheet measures it at VCE = 3 V. Its saturation test uses IB = 12 mA at IC = 3 A, so allow about 250 times the base current.
- 1.9 mA × 250 ≈ 0.48 A, or about 0.40 A after the pin drop ((1.7 − 0.08) mA × 250). So 1 kΩ keeps the transistor saturated up to only about 0.4-0.5 A of motor current.
- That is the same rule as the 470 Ω limit below. 1 kΩ gives only about 0.46 times the base current of 470 Ω, so it gets about half the current.
- So 1 kΩ is fine for the small kit motor at home. It drove it in the 4 Nov bench test (section 8; the kit motor's current was not measured).
- It is too weak for the rig motor at 2-3 A. The transistor would leave saturation and overheat. **Swap it for 470 Ω before the rig.**

Side note, why not the 10k from the DC motor session handout:

- IB = (3.29 − 1.3) / 10k ≈ 0.2 mA, and about 0.08 mA of that goes into the internal 8k resistor. That leaves only about 0.12 mA.
- By the same × 250 rule that only saturates the transistor up to about 0.03 A of motor current (0.12 mA × 250). Even the gain of 1000 would only give about 0.1 A.
- Above that the transistor runs in its linear region. It drops a large part of the 24 V and dissipates up to 24 V × I, far over 2 W, so it overheats.
- The motor never reaches full speed, and the speed-vs-duty curve would show the transistor, not the motor.

Limits of this drive:

- With 470 Ω it saturates up to a little under 1 A (about 3.5-4.15 mA after the 8k, × 250 ≈ 0.9-1.0 A). At about 2 A it is marginal (VCE about 1-1.5 V).
- If the motor needs 2 A or more, upgrade to a logic-level MOSFET with RDS(on) specified at VGS of 3.3 V or less.
- Expect an audible whine at 490 Hz. That is normal.

### 5d. Fallback if the rig's current output does not respond

If the rig's current sense sits inside its own amplifier, driving the armature through the TIP121 bypasses it, and the 1 V/A output stays at 0. Then measure the current yourself with a shunt in the TIP121 emitter.

```
          motor −
             │ C
 P1.6 ──[470R]── B  TIP121
             │ E
             ├──[1k]──┬──────────────── P1.3 / A3 (pin 5)
             │        │       (BAT54S clamp as in 5b)
        [0.47R 2W]  10 µF
             │        │
 star ground ┴────────┴──────────────── LaunchPad GND, 24 V −, rig 0 V
```

- The 10k/10k divider is not used. The shunt voltage goes through the 1k straight to P1.3.
- Shunt voltage = I × 0.47 Ω, so **0.47 V per amp**.
- The shunt only carries current while the transistor is on. When it is off, the motor current freewheels through the 1N5822 and bypasses the shunt. So the reading is **average current × duty**, not the motor's average current. Say this in the report.
- The shunt voltage subtracts from the base drive, so it makes the high-current end of the drive a little weaker.
- 2 W covers about 2 A (2.06² × 0.47 ≈ 2 W).
- The time constant is now 1k × 10 µF = 10 ms, shorter than the 60 ms of 5b. Expect the reading to jitter a bit more.
- R6 matters here too (section 5b). With only about 1k of source resistance it adds about 3.29 V × 1k / 48k ≈ 0.07 V (about 21 counts, about 144 mA at 0.47 V per amp). Remove it anyway.

Change the current line in `loop()` to:

```cpp
long currentmA = (long)currentRaw * VCC_MV / 1023 * 1000 / 470; // pin mV, then 0.47 V per amp: mA = mV * 1000 / 470
```

- `currentRaw * VCC_MV / 1023` is the pin voltage in mV. Dividing mV by 0.47 is the same as × 1000 / 470.
- With VCC_MV = 3290 that is about 6.8 mA per count.
- Worked left to right, the intermediate values are at most 1023 × 3290 = 3,365,670 (before the /1023) and 3290 × 1000 = 3,290,000 (before the /470). Both fit easily in a 32-bit `long` (max about 2.1 billion).

### 5e. Tachogenerator input (P1.1 / A1)

The tachogenerator is a small generator on the motor shaft. Its voltage is proportional to speed. It gives a second speed reading (field 13) to check the optical one (field 10) against.

**What the manual says** (Feedback 33-002 manual, appendix B):

- "nominal 2.5V/1000 r/min". That is where `TACHO_MV_PER_1000RPM 2500` comes from.
- The outputs come "from operational amp", which runs from the rig's ±15 V. So the signal is buffered, and it cannot go beyond about ±13-14 V.
- It is bipolar: the sign follows the direction. "Pin 31 Tachogenerator –ve for clockwise rotation", and pin 32 is +ve for clockwise.
- Speed is about ±2,500 r/min at ±8 V into the rig's power amplifier, and about 2000 r/min on PWM drive. The maximum tacho voltage is not stated. By calculation, 2,500 rpm × 2.5 V per 1000 rpm = 6.25 V.
- The other official manual (33-033) says "approximately 0.35V per 1000 r/min" through a different workboard. So calibrate (section 3).

**Where to pick it up on the rig.** Either:

- the **"tacho" socket on the 33-110 panel** (there is also a reversed, −1, socket), or
- the **34-way socket: pin 32** (+ve for clockwise) or **pin 31** (−ve for clockwise), with **0 V on pin 21**.

**Check the sign first.** The TIP121 only drives the motor one way. The firmware can only read a positive voltage: a negative one is clamped by the BAT54S and reads 0.

1. Leave the network disconnected. Join the rig 0 V to the star ground.
2. Run the motor slowly (low duty).
3. Meter the tacho output against rig 0 V (pin 21).
4. Positive: use it. Negative: use the other one (pin 31 instead of pin 32, or the other socket).
5. At full duty, write down the voltage. It must stay under 14.1 V (the full scale below). Expect a few volts: about 5 V at 2000 rpm if the manual's 2.5 V/1000 rpm is right.

**The network.** **Connect it with the power off** (rig off, LaunchPad USB unplugged). Wire the 0 V first.

```
 Tacho + ──[33k]──┬── node ──[1k]──┬──────────────── P1.1 / A1 (pin 3)
                  │                │      │
                [10k]            1 µF   BAT54S clamp:
                  │                │       diode from P1.1 up to VCC
                  │                │       diode from GND up to P1.1
 Tacho 0 V ───────┴────────────────┴──────────────── LaunchPad GND (star ground)
```

- Tacho 0 V is the rig 0 V (34-way pin 21). It is common with the LaunchPad GND at the star ground.
- The BAT54S is wired as in section 5b, with P1.1 in place of P1.3. It is the same protection idea as the current input.
- If the 1 µF (or 10 µF) is electrolytic, + goes to P1.1.
- **Remove the RXD jumper on J101** first (section 3), or P1.1 reads full scale.

The maths:

- Divider ratio = 10k / (33k + 10k) = 0.233. The pin sees the tacho voltage ÷ 4.3. That is `TACHO_DIV 43` (section 3).
- Full scale (raw 1023): 3.29 V at the pin = 3.29 × 4.3 = **14.1 V** at the tacho (14,147 mV).
- One count = 3290 × 43 / 10230 = **13.8 mV**. At 2.5 V per 1000 rpm that is about **5.5 rpm per count**.
- 2,500 rpm (the manual's top speed): 6.25 V → 1.45 V at the pin → raw about 452. That uses 44 % of the range.
- 2000 rpm: 5.0 V → 1.16 V at the pin → raw about 362.
- The op-amp cannot go beyond about ±13-14 V. 14 V gives 3.26 V at the pin, just under full scale. So the 33k/10k divider never clips in normal use.
- A negative voltage is clamped. At −14 V the clamp carries only about 0.34 mA. The pin sits a little below GND and reads 0. Nothing is damaged.
- Source resistance = (33k ∥ 10k) + 1k = 7.67k + 1k = 8.67k.
- With 1 µF the time constant is 8.67k × 1 µF = **8.7 ms**. That smooths the commutator ripple and settles well inside one 500 ms window.
- With 10 µF it is 87 ms. The reading is steadier, but it takes about 0.43 s (5 time constants) to settle after a speed change. Start with 1 µF. Use 10 µF only if field 12 jitters.

## 6. Serial line format (the transmit array)

9600 baud. One line every 500 ms. Values are separated by commas, with no spaces and no header. `Serial.println()` ends each line with a carriage return and a newline, so trim the line before splitting it.

Why 9600: it is what the original `firmware.cpp` uses (`Serial.begin(9600)`, an unchanged line), and it is plenty. The G2ET's eZ-FET can run faster (its baud rate is configurable, SLAU772), but a line of up to about 60 characters takes only about 60 ms of each 500 ms window. The dashboard must use the same 9600.

| Index | Name | Unit | Range |
|---|---|---|---|
| 0 | `JS_Centre` | 1 = pressed | 0 or 1 |
| 1 | `JS_U_D` | raw ADC | 0-1023 |
| 2 | `JS_L_R` | raw ADC | 0-1023 |
| 3 | `lightSensor` | raw ADC | 0-1023 |
| 4 | headlight | 1 = on (lightSensor > 220) | 0 or 1 |
| 5 | `tempTenths` | tenths of a °C (180 = 18.0 °C) | 0-3290 |
| 6 | S2, right indicator switch | 1 = pressed | 0 or 1 |
| 7 | S4, left indicator switch | 1 = pressed | 0 or 1 |
| 8 | motor `duty` | 0 = off, 255 = fully on | 0-255 |
| 9 | `brake` | 0 = off, 255 = full brightness | 0-255 |
| 10 | `rpm` | motor-shaft rpm from the optical pulses (SLOTS = 8, steps of 15 rpm) | 0 upwards |
| 11 | `currentmA` | mA, always 0 since change 12 (no current input) | 0 |
| 12 | `tachoMv` | tachogenerator voltage at the rig, mV (13.8 mV per count) | 0-14147 |
| 13 | `tachoRpm` | motor-shaft rpm from the tachogenerator (`tachoMv` × 1000 / `TACHO_MV_PER_1000RPM`) | 0-5658 with the constant at 2500 |

Fields 12 and 13 are new in CHANGE 11. The line used to have 12 values; it now has 14.

Example lines (made up, for illustration):

```
0,512,509,180,0,221,0,0,0,0,0,0,0,0
0,788,511,310,1,221,1,0,128,0,3675,0,0,0
```

The second line is duty 128 with the right indicator on, during the home speed test (section 7a), with the tacho network input grounded.

Timing:

- One line every 500 ms, measured with `millis()`. On the board on 4 Nov: 21 lines in 10 s, 501-503 ms apart.
- A line is at most about 60 characters, counting the CR and LF at the end (the second example is 40, so 42 with CR/LF). A line with every field at its realistic maximum (rpm 2500) is 56, so 58 with CR/LF. At 9600 baud one character takes about 1.04 ms (10 bits), so a line takes about 44-60 ms to send. The loop waits for only part of that, because the first 16 characters go straight into the transmit buffer. That is fine inside a 500 ms window.
- About 2 s of silence after a reset (the Energia crystal check).
- The dashboard ignores any line that does not have exactly 14 fields (`NUM_FIELDS = 14` in `MSP430_Dashboard.pde`). The first line after connecting is often cut short.

## 7. Home tests before Thursday 5 Nov

Do these at home so the lab session is only for rig measurements. `VCC_MV` is already set to the measured 3290 (section 3). `SLOTS` is 8 and `TACHO_MV_PER_1000RPM` is 2500. The expected numbers below use those values.

### 7a. Speed counting self-test

The PWM on P1.6 is about 490 Hz (16 MHz / 32654 = 489.99 Hz). Feed it into the speed input and the firmware should count it.

1. Build the 15k/27k divider on P2.2 (section 5a). Optional 5 V check: the node should read about 3.2 V. Easiest source is the LaunchPad's own USB 5 V, if a pin or test point marked 5V or VBUS is on the silkscreen; it shares GND. Wire it with the USB unplugged. With a separate 5 V supply, join its negative to LaunchPad GND, power the LaunchPad first, and never leave 5 V on the divider while the LaunchPad is unpowered. Full steps: CHANGES.md, change 2, test step 4.
2. Remove jumper J7 for P1.6.
3. Jumper P1.6 **straight to the P2.2 node**, with the 27k still fitted. Do not go in through the 15k: 3.29 V through the divider gives only about 2.1 V, which is below the 2.47 V worst-case "high" threshold.
4. Fix the duty in the code. This is required for the exact count. Add a temporary line `duty = 128;` on the line after the duty `if`/`else` block (just before `if (duty != lastDuty)`), and upload. Repeat with `duty = 64;` and `duty = 192;`, re-uploading each time. Remove the line afterwards.
   - A joystick-held duty is not valid for the exact count. ADC noise makes `duty` flip between neighbouring values, and each change calls `analogWrite()`, which briefly drops P1.6 to a plain output (Energia `wiring_analog.c` calls `pinMode`, which clears the function-select bit). That can add extra edges, so the count reads high and drifts.
   - The joystick is still fine for a rough check that the rpm field moves, and for step 6.
5. At every fixed duty, expect about **245 counts per 500 ms**. With `SLOTS 8` the rpm field reads about **3,675** (245 × 60000 / (8 × 500)), or 3,667 if the window was 501 ms. Each pulse more or less moves it by 15 rpm. (With the old `SLOTS 1` it was about 29,400, which is 8 times more.)
6. With the temporary line removed: joystick centred (duty 0) and full up (duty 255) must read **0**. At 0 and 255 the pin is held low or high, and nothing is rewritten while the value stays put, so there are no edges.
7. Remove the jumper. The rpm field must read **0**. This proves the 27k holds the pin low and there are no noise counts.
8. Check the dashboard gets a valid line about every 0.5 s and writes its log file.

What it means:

- About double, or a count that drifts high, means extra edges. Check that the duty is fixed in the code (step 4) and that CHANGE 9 is in place (`analogWrite` only when the value changes).
- This test checks the **counting and the maths, not clock accuracy**. The PWM and `millis()` both run from the same internal oscillator (DCO), so a clock error cancels out. Absolute accuracy can only be checked against the rig's tacho or a scope.

### 7b. Current input test

Build the network from section 5b. Watch the `currentmA` field (index 11). Each step gives the number with R6 removed first, then the number if R6 is still fitted.

1. Network input to GND: raw 0-2, so 0-12 mA (the firmware drops the fraction: 2 × 6580 / 1023 = 12.9, sent as 12). With R6 still fitted: raw about 116, so about 746 mA (section 5b).
2. Network input to LaunchPad VCC (3.29 V): the pin sees 1.645 V, raw about 511, so about **3286 mA**. With R6 still fitted: the pin sees about 1.83 V, raw about 569, so about 3659 mA.
3. Put a pot between VCC and GND and feed its wiper to the input. Measure the input with a multimeter. With R6 removed, at each setting the mA field should match the meter's volts × 1000 **within about 2 %**. With R6 fitted, use the calibration from section 5b instead.
4. Filter check: feed the P1.6 PWM into the network input (remove the speed-test jumper first). With R6 removed, at duty 128 expect raw about **256 ±3** (about 1650 mA). At duty 64 expect raw about 128 (about 820 mA). With R6 fitted, duty 128 gives raw about 343. A steady reading that scales with duty proves the 10 µF averages a 490 Hz chopped signal.

Do not press the LaunchPad's P1.3 button (S1) during these tests (section 5b).

### 7c. Tacho input test (P1.1)

Build the network from section 5e. Watch `tachoMv` (field 12) and `tachoRpm` (field 13). The numbers below use the firmware's own integer maths: `tachoMv = raw × 3290 × 43 / 10230` and `tachoRpm = tachoMv × 1000 / 2500`, each with the fraction dropped.

1. **Remove the RXD jumper on J101** (USB unplugged). Keep TXD. Plug back in and check the lines still arrive every 0.5 s with 14 values.
2. **Network input to GND:** raw 0-2, so `tachoMv` 0-27 and `tachoRpm` 0-10 (raw 1 gives 13 mV and 5 rpm; raw 2 gives 27 mV and 10 rpm).
3. **Network input to LaunchPad VCC (3.29 V):** the pin sees 3.29 × 10 / 43 = 0.765 V, so raw is about 238 (1023 × 10 / 43 = 237.9).
   - raw 238 gives `tachoMv` **3291** and `tachoRpm` **1316**.
   - raw 237 gives `tachoMv` 3277 and `tachoRpm` 1310.
   - `tachoMv` should come out at the input voltage in mV (about 3290). That proves the × 4.3 is right.
4. **Pot check:** put a pot between VCC and GND and feed its wiper to the network input. Measure the input with a multimeter. `tachoMv` should match the meter's volts × 1000 within about 2 %. At low settings allow a couple of counts (one count is 13.8 mV).
5. **If it reads full scale all the time** (raw about 1023, `tachoMv` 14147, `tachoRpm` 5658), the RXD jumper is still fitted. The eZ-FET is holding P1.1 high. This is exactly what the board read on 5 Nov with RXD fitted (section 8).

With the RXD jumper removed and no network fitted, P1.1 floats and the tacho fields can show any value. Ignore them until the network is in place.

### 7d. Features regression checklist

Tick each one with the new firmware:

- [ ] Right indicator lights while S2 (P2.5) is held. Left indicator lights while S4 (P2.4) is held. Fields 6 and 7 show 1.
- [ ] Headlight comes on when field 3 goes above 220 (cover or light the LDR) and field 4 shows 1.
- [ ] Joystick centre button (now on P2.3) gives 1 in field 0.
- [ ] Motor duty (field 8) is 0 with the stick centred and rises smoothly to 255 at full up. The old code was already at full by about JS_U_D 767.
- [ ] Brake light gets **brighter** the further down you pull, up to 255 in field 9. The old code did the opposite.
- [ ] Between JS_U_D 500 and 550 both duty and brake are 0.
- [ ] Temperature (field 5 ÷ 10) matches the old firmware. Both use the 3.3 V full scale, which is right for this board. On 4 Nov raw 56 gave 18.03 °C with the old code and 18.0 °C with the new.

## 8. Bench test, 4 Nov 2026

The new firmware was flashed with PlatformIO and DSLite (section 2) and tested on the MSP-EXP430G2ET. The build used RAM 144 of 512 bytes and flash 4978 of 16384 bytes, with no warnings. The application board still had the old wiring: S1 on P2.2, S3 on P2.3, joystick SEL on P1.3. There was no rig, no current network and no speed divider. The TIP121 on P1.6, through the 1 kΩ base resistor, was switching the small kit motor, and the kit motor was powered from the LaunchPad's 5 V (USB).

**Supply.** VCC measured 3290 mV (3289-3292 over 11 readings) with the internal 2.5 V reference (section 3).

**At rest (10 s).**

- 21 lines, all exactly 12 whole numbers. Mean interval 502 ms (501-503).
- JS_U_D 510-511, JS_L_R 531-532, light 715-716, headlight 1, temperature 18.0-18.3 °C, duty 0, brake 0, rpm 0.
- currentmA about 6573. This is expected: A3 read 1021-1023 because R6 and the SEL wiring pull P1.3 high (section 5b).

**Interactive (2 min, 239 lines).** The first line was cut short because logging started mid-line, as expected.

| Check | Result |
|---|---|
| Motor duty follows the stick | Pass. JS_U_D 560 → duty 5, 627 → 41, 717 → 90, 916 → 197, 1010 → 247. |
| Brake | Pass. JS_U_D 369 → brake 66, 262 → 121, 71 → 218, 7 → 251. |
| Every line against the `map()` formulas | Pass. 0 mismatches. Duty and brake were never both non-zero. |
| Steering (JS_L_R) | Pass. 22 (left) to 994 (right). |
| Joystick centre via S3 on P2.3 | Pass. Field 0 went to 1 when S3 was pressed. |
| S4 | Pass. Field 7 = 1. |
| S2 | **Not seen.** Field 6 never showed 1. Recheck. |
| Light sensor | **Not seen to change** on 4 Nov (722-733). Rechecked on 5 Nov: it works, see below. |
| Temperature | **Jumped to 34.4 °C** on the two lines where duty was 247 (stick fully up). Normal 18-19 °C at duty 197 and below. See below. |
| rpm | Stray values of 120-1440 while the stick moved. P2.2 is floating with no divider fitted (section 5a). Expected. |

**The temperature jump.** 34.4 °C is about 0.16 V more at A7 than 18 °C. It is not a code effect: the code reads A7 the same way at every duty.

- The kit motor ran from the LaunchPad's USB 5 V. So the motor current, and the noise from its brushes, flowed in the same ground and supply as the LM35 and the ADC.
- Near full duty that current is largest, so the A7 reading was pushed up.
- At rest the reading also wandered between 17.0 and 19.6 °C (about ±4 counts, 0.32 °C per count).
- At home: power the kit motor from a separate supply. Join its negative to the LaunchPad GND at one point only, the TIP121 emitter. A flyback diode is already fitted across the kit motor; keep it.
- Lab implication: the rig motor runs from its own 24 V supply, and the star ground at the TIP121 emitter (section 5) keeps its current out of the LaunchPad ground.
- Consider the output RC from the LM35 datasheet (for example 75 Ω and 1 µF) or averaging several readings.
- This is recorded as an observation, not a code change.

**Light sensor and headlight, rechecked 5 Nov.** Segment a of the 7-segment display is the headlight (P2.7, from the brief's board connections), and it looked "always on". A 60 s log showed the sensor and the code both work:

| Condition | Light reading (field 3) | Headlight (field 4, segment a) |
|---|---|---|
| Room light | 310-320 | On |
| Phone torch on the LDR | 70-100 | Off |
| Partly covered with a finger | 160-350 | Mostly on |
| Covered | up to 592 | On |

The circuit is a 10 kΩ resistor from 3.3 V to P1.0 and the LDR from P1.0 to GND, so more light gives a lower reading. The code turns the headlight on above 220. That line is unchanged from `firmware.cpp`. In this room the reading (about 315) is above 220, so the room counts as "dark" and segment a stays on. The torch turns it off every time. So this is a threshold choice, not a fault. Check the reading under the lab lights before deciding whether to raise 220 (about 450 would be off in this room and on when the LDR is covered); any change would be a new, documented CHANGE 12 (CHANGE 11 is now the tacho). On 4 Nov the room reading was about 720: either the room was darker, or J6 (LED1) was still fitted and holding P1.0 up (not confirmed).

**Formatting and CHANGE 11, 5 Nov.**

| Check | Result |
|---|---|
| Formatting changed nothing but spaces | Pass. `firmware.hex` before and after formatting was byte-identical (`cmp` found no difference). Code identical with spaces removed; comment text identical. |
| Build with CHANGE 11 | RAM 144 of 512 bytes, flash 5122 of 16384 bytes. |
| Serial line | Pass. Every line had 14 values, 0 bad lines, 501-503 ms apart. Taking P1.1 off the UART did not affect sending. |
| Tacho fields with the J101 RXD jumper still fitted | raw about 1023, so `tachoMv` 14,147 and `tachoRpm` 5,658. **Exactly as predicted**: the eZ-FET's UART output holds P1.1 high. Remove the RXD jumper before using the tacho (section 3). |
| Dashboard | Updated to 14 fields. Optical and tacho rpm shown side by side, tacho volts underneath. The parser self-test accepted two good 14-field lines and logged them with the new header, and rejected a 12-field line and 4 other bad lines. |

**Not testable yet:** speed (needs the divider or the self-test jumper), current (needs the network), the tacho with its network (needs the RXD jumper off and the network built, section 7c), and anything on the rig.

### Rig session, 5 Nov 2026 (optical sensor not working yet)

**What was connected.** The board ran `ev_msp430` (`SLOTS 8`, `TACHO_DIV 43`, `TACHO_MV_PER_1000RPM 2500`). The optical sensor's cut cable was wired like this. The output type was not known. Brown had a 10k pull-up to the LaunchPad 3.3 V (the option B wiring).

```
 red ───────────── 5 V on the application board
 black ─────────── GND (rig 0 V and LaunchPad GND joined)
 brown ──[10k]──── LaunchPad 3.3 V
   (at first the brown/10k junction was NOT wired to P2.2, see test A)
```

No tacho and no current wiring yet.

**The two 90 s runs showed nothing.**

- Run 1: 90 s, 167 lines. Run 2: 90 s, 179 good lines plus 1 garbled first line when the port opened.
- The joystick read 512-521 the whole time. That is inside the 500-550 dead band, so duty was 0 and **the board never drove the motor**. The motor did not turn (confirmed at the time).
- rpm was 0. In run 2 one window showed 15 rpm, which is one single pulse.
- Tacho and current did not change (see the table below).
- So nothing about the sensor could be judged from these runs. Next time, identify the sensor first by turning the disc by hand (decision tree below). Only drive the motor from the stick after the 470 Ω base resistor swap (to-do list), and then check that field 8 (duty) is above 0.

**"Nothing connected" signatures.** These readings mean "no real signal yet", not a measurement. Learn to recognise them:

| Field | Reading on 5 Nov | What it means |
|---|---|---|
| rpm (field 10) | 0 | No edges on P2.2. |
| `tachoMv` (field 12) | 14,119-14,147 | P1.1 is held high: the J101 RXD jumper is still fitted (the eZ-FET holds P1.1 high), or nothing is on P1.1. |
| `tachoRpm` (field 13) | 5,647-5,658 (about 5,650) | Same cause as `tachoMv`. |
| `currentmA` (field 11) | 6,573-6,580 | R6 pull-up holding P1.3 high. The current network is not connected. |

**Finding the fault with a test sketch.** A small test sketch (below) prints the P2.2 level every 100 ms and counts falling edges. It sets P2.2 as a plain `INPUT`, the same as the firmware.

1. **Test A (60 s, 594 readings): P2.2 = 0 the whole time, 0 edges.** Cause: **P2.2 was not connected at all.** Brown went only to the 10k pull-up; the junction was not wired to P2.2. A pin with nothing on it floats, and here it read 0. Fix: wire the brown/10k junction to P2.2.
2. **Test B, after adding that wire (60 s, 594 readings): P2.2 = 1 the whole time, 0 edges.** The pull-up works, but brown never pulled the pin low. Whether the disc was turned during test B is **not confirmed**.

**Decision tree for next time.** Rig and board powered, motor off, turn the disc slowly by hand, use the meter. While you do this, **do not connect brown straight to P2.2**: an emitter-follower or driven output can reach about 5 V, above the 3.59 V limit.

1. Power off. Take the 10k off brown **and unplug the wire from brown to P2.2 that was added for test B**, so brown is connected to nothing. Power on and meter brown to GND while turning.
   - It swings between about 0 V and 4-5 V by itself: **driven output**. Use the 15k/27k divider (section 5a, option A), no pull-up.
   - It stays at 0 V: go to step 2.
2. Fit the 10k from brown to **GND** (a pull-down, not to 3.3 V). Meter while turning.
   - It rises to about 3-5 V as silver passes: **emitter-follower output** (it pulls up). Wire brown → 15k → P2.2 → 27k → GND (section 5a, option C). Do **not** use the 10k pull-up to 3.3 V; it hides this type, which fits test B.
   - Still 0 V: brown is probably not a sensor output. Repeat steps 1-2 with **orange**. (An open-collector output would also read 0 V with a pull-down. Test B, with the pull-up, never saw brown go low, but it is not confirmed that the disc turned. So if neither wire responds, repeat the pull-up check from section 5a, step 3, turning the disc.)
3. **Phone-camera check.** Look at D1 and D2 through a phone's front camera. A lit IR LED shows a faint purple glow. No glow: red is not the LED supply, or the LEDs are damaged. (If the board had no LED resistors, 5 V straight on red could burn them out. That is why the identification in section 5a, step 2, uses a current-limited supply.)

**The test sketch.**

```
volatile unsigned int falls = 0;
void countFall() { falls++; }
void setup() {
  Serial.begin(9600);
  pinMode(P2_2, INPUT);                       // same as ev_msp430: external pull-up only
  attachInterrupt(P2_2, countFall, FALLING);
}
void loop() {
  Serial.print("P2.2=");
  Serial.print(digitalRead(P2_2));
  Serial.print(" falls=");
  Serial.println(falls);
  delay(100);
}
```

Line by line:

- `volatile unsigned int falls = 0;` is the count of falling edges. `volatile` because the interrupt changes it behind `loop()`'s back.
- `void countFall() { falls++; }` is the interrupt routine. It adds 1 for every falling edge.
- `Serial.begin(9600);` uses the same speed as `ev_msp430`, so the same monitor command works.
- `pinMode(P2_2, INPUT);` makes P2.2 a plain input with no internal pull-up, the same as `ev_msp430` (CHANGE 2).
- `attachInterrupt(P2_2, countFall, FALLING);` runs `countFall` each time P2.2 goes from 1 to 0.
- `Serial.print("P2.2=");` and `Serial.print(digitalRead(P2_2));` print the pin level now, 0 or 1.
- `Serial.print(" falls=");` and `Serial.println(falls);` print the edge count so far and end the line.
- `delay(100);` waits 100 ms, so you get about 10 lines a second.

With a working sensor, P2.2 toggles between 0 and 1 as the marks pass, and `falls` goes up by 8 per turn of the disc.

**How to flash it, then go back.**

1. Make a new folder **next to** `ev_msp430`, not inside it (for example `p22_test`). Copy `platformio.ini` into it and save the sketch as `p22_test.ino` in it.
2. In a terminal in that folder, run `pio run -t upload`, then `pio device monitor -p /dev/cu.usbmodem2103` (section 2).
3. When done, press Ctrl+C. Go back to the `ev_msp430` folder and run `pio run -t upload` again. Check the lines have 14 values and arrive every 500 ms.

After the session the board was reflashed with `ev_msp430`. Checked: 14-field lines, 0 bad lines, 500-502 ms apart.

**Still to do on the rig.**

- [ ] Identify the sensor output (decision tree above).
- [ ] Connect the tacho: find its socket and sign, remove the J101 RXD jumper, build the 33k/10k network (section 5e).
- [ ] Connect the current input network (section 5b).
- [ ] Swap the TIP121 base resistor from 1 kΩ to 470 Ω (section 5c).
- [ ] Drive the motor from the joystick.
- [ ] Calibrate the tacho (section 9, step 9).
- [ ] Three-way speed comparison (section 9, step 10).

## 9. Lab checklist for Thursday 5 Nov

> **Resume here next time:** the 5 Nov rig session stopped at the optical sensor. Start with section 8, "Rig session, 5 Nov 2026 (optical sensor not working yet)". Its decision tree and to-do list say what is left. The steps below are still the full order.

Do these in this order. Power off for every wiring change. Do 1-7 before relying on any reading.

**Before you start:**

- Swap the TIP121 base resistor from 1 kΩ to 470 Ω (section 5c). The 1 kΩ is fine for the kit motor but too weak for the rig motor at 2-3 A.
- **Remove the RXD jumper on J101** (keep TXD) if it is not already off (section 3). Otherwise the tacho reads full scale.

1. **Identify the speed sensor wires** with the meter procedure in section 5a (diode test, 5 V supply with a 30 mA limit, brown and orange against black while turning the disc). Decide: driven output (15k/27k divider), open collector (10k pull-up) or emitter follower (15k/27k divider, no pull-up). **Or, if the technician has a 34-way breakout, use the 34-way socket instead** (pin 8 or 7 for speed, pin 21 for 0 V, section 5a option D) and skip the wire identification.
2. **Scope the speed output.** First unloaded, then through the divider (or the pull-up). Note the high and low levels and any noise.
3. **Confirm `SLOTS` by counting.** Turn the disc slowly by hand through one full turn and count the pulses on one track (or the black marks on that track). The manual says 8. Cross-check later: slots = pulse frequency × 60 / handheld rpm.
4. **Find the tacho output and its sign** (section 5e). Use the "tacho" socket on the 33-110 panel, or 34-way pin 32 (or 31) with 0 V on pin 21. Run the motor slowly with the network disconnected and meter it. Use the output that is **positive** for the TIP121's drive direction. Note its voltage at full duty (it must be under 14.1 V).
5. **Measure the current output's maximum and polarity before connecting it** to the network. If it goes negative, the clamp holds the pin near GND and the reading sits at 0.
6. **Check the current output responds to the TIP121 drive** (rig amplifier disconnected from the armature first). If it stays at 0, use the shunt fallback (section 5d).
7. **TIP121 VCE at full duty.** A small value (about 1-1.5 V or less) means it is saturated. If it is large, the drive is too weak for this motor.
8. **Set `SLOTS`** in the sketch only if the count in step 3 was not 8, and reflash.
9. **Calibrate `TACHO_MV_PER_1000RPM`** (section 3). At 2-3 steady speeds, read the handheld tachometer **on the motor shaft or the brake disc** and field 12 (`tachoMv`) at the same moment. Work out tachoMv × 1000 / handheld rpm for each. If they agree, put the average in the sketch and reflash.
10. **Three-way speed comparison.** At several duties, read the optical rpm (field 10), the tacho rpm (field 13) and the handheld tachometer (motor shaft or disc). Hold the stick steady at each point, or use the temporary `duty = N;` line from section 7a step 4 for exact duties. Wait about 3 s at each point so the readings settle. Aim for agreement within ±5 % (outcome O3).
11. **Slow duty sweep.** Stop the serial monitor (Ctrl+C) and run the dashboard with CSV logging on. Step the duty from 0 to 255 and hold each point for about 3 s so the reading settles.

Tacho calibration (step 9):

| Speed point | Handheld rpm | `tachoMv` (field 12) | mV per 1000 rpm = tachoMv × 1000 / handheld rpm |
|---|---|---|---|
| 1 | | | |
| 2 | | | |
| 3 | | | |
| Average, set as `TACHO_MV_PER_1000RPM` | | | |

Three-way speed comparison (step 10). All three are motor-shaft rpm.

| Duty (field 8) | Optical rpm (field 10) | Tacho rpm (field 13) | Handheld rpm | Optical vs handheld (%) | Tacho vs handheld (%) |
|---|---|---|---|---|---|
| 64 | | | | | |
| 128 | | | | | |
| 192 | | | | | |
| 255 | | | | | |

Record your measurements:

| Item | Value | Notes |
|---|---|---|
| TIP121 base resistor swapped 1 kΩ → 470 Ω? (Y/N) | | |
| J101 RXD jumper removed, TXD kept? (Y/N) | | |
| R6 (47k on P1.3) removed? Zero reading with network input grounded (mA) | | |
| VCC (mV), set as `VCC_MV` (3290 measured 4 Nov) | | |
| Speed source used: sensor cable or 34-way socket (which pin) | | |
| Sensor cable wire functions (brown, red, orange, black), from the meter | | |
| Sensor LED resistor on the board? (Y/N; 220 Ω added?) | | |
| Speed output type: driven 0-5 V, open collector or emitter follower | | |
| Speed output high level (V) | | |
| Speed output low level (V) | | |
| Level at P2.2 through the divider or pull-up (V, high and low) | | |
| Pulses per turn counted on one track (`SLOTS`, manual says 8) | | |
| Tacho source used (33-110 socket, or 34-way pin 32/31) | | |
| Tacho sign for the TIP121 drive direction (+/−) | | |
| Tacho voltage at duty 255 (V, meter) | | |
| `TACHO_MV_PER_1000RPM` after calibration (manual: 2500) | | |
| Current output max (V) and at what duty | | |
| Current output polarity | | |
| Current output follows TIP121 drive? (Y/N) | | |
| TIP121 VCE at duty 255 (V) | | |
| Motor current at duty 255 (A) | | |
| CSV log file name | | |

## 10. Known limitations

- **rpm accuracy follows the internal clock (DCO):** ±3 % from 0 to 85 °C (±0.5 % typical, ±6 % worst case overall). The 500 ms window adds about ±0.2 % from `millis()` steps.
- **rpm resolution** is 120 / SLOTS rpm per pulse with a 500 ms window. With `SLOTS 8` that is **15 rpm** per pulse (under 1 % at 2000 rpm, but coarse at low speed). To halve the step, change `500` in the `elapsed >= 500` line to `1000` (one line per second).
- **`SLOTS 8` comes from the manual.** It must be confirmed by counting on the rig (section 9). If the count differs, every optical rpm reading is off by the same ratio until `SLOTS` is fixed.
- **The LM35 is powered from LaunchPad VCC (3.29 V measured).** That is about 0.7 V below its 4 V minimum. Its output stays under 1.5 V, so the ADC is safe, but the reading is outside its rated conditions. Move it to 5 V if one is available.
- **The temperature reading is noisy and picks up the motor drive.** At rest it wandered 17.0-19.6 °C (about ±4 counts, 0.32 °C per count). With the kit motor near full duty, powered from the LaunchPad's USB 5 V, it jumped to 34.4 °C (section 8). Keep motor current off the LaunchPad ground return, and consider the LM35 output RC or averaging.
- **`delay(250)` in the indicator code** (kept from the original) makes the switches feel slow and stretches the 500 ms window. rpm still divides by the real elapsed time, so the value stays correct.
- **Gears are dropped.** The brief's LO9 asks for gear changes with S1 and S3, and LO1 asks for ALL switch states. An EV has no gearbox, but **confirm this with the lecturer in writing (email)** before the 3 Dec demo.
- **Motor and brake light cannot both be on.** P1.6 and P2.6 share one timer channel (TA0.1, one duty register). The 500-550 dead band keeps them apart. An independent brake PWM would need a Timer1 PWM pin, and those are all in use.
- **The current reading needs a lab check.** The rig's current output range, polarity and whether it sees the TIP121 drive are unknown until Thursday (sections 5b, 5d and 9). R6 must be removed or calibrated out (section 5b).
- **The tacho constant comes from a manual, and the two manuals disagree.** The Feedback 33-002 manual says 2.5 V per 1000 rpm (used for `TACHO_MV_PER_1000RPM 2500`). The 33-033 manual says about 0.35 V per 1000 rpm, through a different workboard. Until it is calibrated against the handheld tachometer (section 9), field 13 may be wrong by a fixed factor. Field 12 (mV) does not depend on it. If the real figure is near 0.35 V, one count would be about 40 rpm (13.8 mV / 0.35 mV per rpm), so the tacho rpm would be coarse.
- **A negative tacho voltage reads 0.** The tacho is bipolar. The BAT54S clamps a negative voltage and the ADC reads 0. Use the output that is positive for the drive direction (section 5e). The firmware cannot show direction.
- **The motor current may be up to 1 A, per the Feedback 33-002 manual.** That is near the top of what 470 Ω keeps saturated (a little under 1 A, section 5c), so check the TIP121 VCE at full duty (section 9). It also means the current input (full scale 6.58 A, 6.43 mA per count) only uses about 155 of its 1023 counts at 1 A.
