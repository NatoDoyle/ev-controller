# Changes from firmware.cpp to ev_msp430.ino

This file lists every change between your original firmware and the new sketch. For each change it shows what the code was, what it is now, why it changed, where the evidence comes from, and how to test it on the board.

- `archive/firmware.cpp` is your original code. It is kept unchanged as the reference, and it still works on the board.
- `Submission/Code/ev_msp430/ev_msp430.ino` is the new firmware. It compiles for the MSP430G2553 with the Energia framework, with no warnings from the sketch. It uses 144 of 512 bytes of RAM and 5122 of 16384 bytes of flash (with change 11).
- The board is the **MSP-EXP430G2ET** LaunchPad (the one with the eZ-FET debugger). Its guide is SLAU772. It is built and flashed with PlatformIO using the `platformio.ini` in this folder (README section 2); Energia is not needed. (In Energia the board would be "MSP-EXP430G2ET w/ MSP430G2553".) Its pin map is the same as the older MSP-EXP430G2553 LaunchPad, so `P1_6`, `P2_2`, `A3` and so on mean the same pins.
- Every changed or new line in the new file either has a comment that starts `CHANGE n`, or sits inside a block (a function, an `if`, a `for` or the transmit array) whose opening line has one. All of that block belongs to the same change. Examples are the closing braces and the labelled fields of the transmit array. To find change 7, search the file for `CHANGE 7`.
- A few lines say `CHANGE 1+3`, `CHANGE 1+4`, `CHANGE 6+10`, `CHANGE 7+9`, `CHANGE 8+9` or `CHANGE 10+11` because one line serves two changes.
- Original lines that moved but did not change, such as `if (JS_U_D > 550) {`, keep their original comment. Any other line is your original, with the same code and the same comment text.
- On 5 Nov you asked for the sketch to be formatted, and chose the compact style. So "unchanged" now means "same code and same comment text". The spacing of every line follows the formatting pass, described in "Formatting pass (5 Nov)" below. It changed spaces and blank lines only.
- Code below is copied from the two files. "Before" code is copied exactly from `firmware.cpp`, with its original spacing. "After" code is copied exactly from the formatted `ev_msp430.ino`. Only blank lines are left out, to save space. Where lines from another change sit in between, a `// ...` line marks the gap.
- The wiring that goes with these changes is in `README.md`. This file only summarises it.
- Do all wiring and jumper changes with the LaunchPad USB unplugged and the rig supply off (see `README.md`, section 5).

Documents cited below:

| Short name | Document |
|---|---|
| SLAS735 | MSP430G2553 datasheet (pin functions, input thresholds, pull-up values, absolute maximum ratings) |
| SLAU144 | MSP430x2xx Family User's Guide (CPU, interrupts, ports) |
| SLAU772 | MSP-EXP430G2ET LaunchPad Development Kit User's Guide, the board used here (3.3 V supply, LED jumpers J6/J7/J8, R6/C12 on P1.3, backchannel UART, crystal) |
| SLAU318 | MSP-EXP430G2 LaunchPad User's Guide, the older board (only used for the 3.6 V note in change 6) |
| Energia `wiring_analog.c` | Energia core source for `analogWrite` and `analogRead` |
| Energia `wiring_digital.c` | Energia core source for `pinMode` and the Port 2 interrupt handler |
| TIP120/D | TIP120/121/122 Darlington transistor datasheet |
| Feedback 33-002 manual | Feedback "Analogue Servo Fundamentals Trainer" manual 33-002, Edition 03 (2000), appendix B. Official manual; it covers the 33-100 mechanical unit used in the lab (motor, brake disc, 8-cycle optical tracks, tachogenerator "nominal 2.5V/1000 r/min", 34-way socket pins). The comments in `ev_msp430.ino` call it "the Feedback 33-100 manual" |
| Feedback 33-033 manual | Second official Feedback manual for the same mechanical unit, Edition 01 (2008). Used only to show the tacho scale differs between workboards ("approximately 0.35V per 1000 r/min") |

---

## Formatting pass (5 Nov)

You asked "please format the ev_msp430.ino file" and chose the compact style. This pass changed only spaces, blank lines and the spacing around comments. No code and no comment wording changed.

What changed:

- The blank line after every statement is gone. Blank lines now only separate blocks (the defines, the variables, `setup()`, each `if` block in `loop()` and so on).
- Spaces at the ends of lines are removed.
- Every `//` comment has one space before it and one space after it. So `//define P2.0 as right indicator light` is now `// define P2.0 as right indicator light`. The comments on the transmit-array lines (change 10) are lined up in a column on purpose, and they keep that alignment.
- Indents stay at 2 spaces per level, as before.
- The file went from 218 lines to 135 lines (counted before change 11 was added).

Example, the change 2 loop line before and after formatting (the gap before `//` shrank to one space, and the space at the end of the line was removed):

```
  for (int pin = 11; pin <= 13; pin++) {    // CHANGE 2: start at 11 (P2.3), P2.2 must not get a pull-up
  for (int pin = 11; pin <= 13; pin++) { // CHANGE 2: start at 11 (P2.3), P2.2 must not get a pull-up
```

How we know nothing else changed:

1. The compiled program, `firmware.hex`, was byte-identical before and after formatting (`cmp` found no difference). Spaces and comments never reach the chip, so this is the strongest check.
2. With all whitespace removed, the code of the two versions is identical, token for token.
3. With the spacing ignored, the comment text is identical.

`firmware.cpp`, your original, was not touched. The "Before" quotes below still show its original spacing.

---

## Summary

| # | What changed | Type | What it serves |
|---|---|---|---|
| 1 | Gear code removed (`gearPos`, `displayValue[4]` (unused), S1/S3 defines, gear blocks, gear prints). P2.2 and P2.3 reused. | Requirement change | LO 9 (gears) dropped. Frees two pins for the rig. |
| 2 | Pull-up loop now runs 11 to 13, not 10 to 13. `pinMode(SPEED_IN, INPUT)` added. | New feature (part of 3) | Rig speed sensor |
| 3 | Speed sensor: interrupt counts falling edges on P2.2, rpm worked out every 500 ms. `SLOTS` is 8 (Feedback 33-002 manual). | New feature | Rig speed sensor |
| 4 | Joystick centre button moved from `analogRead(A3)` to `digitalRead(P2_3)` with a pull-up | New feature (frees A3 for 5) | LO 1 (read all switches), rig current |
| 5 | Rig motor current read on A3 (P1.3) and converted to mA | New feature | Rig current sense |
| 6 | `VCC_MV` constant (3290, measured). Temperature now sent as whole tenths of a degree, worked out with integer maths. `analogReference` comment now says 3.29 V. | Tidy-up / integer maths (not a bug fix on this board: the old 0.322 factor was right) | LO 2 (temperature), LO 3 (whole-number transmit array), rig current scaling (change 5 uses `VCC_MV` too) |
| 7 | Motor duty = `map(JS_U_D, 550, 1023, 0, 255)` | Bug fix | LO 6 (motor speed) |
| 8 | Brake = `map(JS_U_D, 500, 0, 0, 255)` | Bug fix | LO 6 (brake light intensity) |
| 9 | `analogWrite` only called when the value changes | Bug fix | LO 6, and makes the speed test valid |
| 10 | Transmit array `long tx[14]` (was 12 before change 11) sent as one CSV line every 500 ms. Old prints removed. | New feature and tidy-up | LO 3 (transmit array), LO 4 (serial), LO 5 (dashboard) |
| 11 | Tachogenerator read on A1 (P1.1, the unused UART receive pin) and converted to mV and rpm. Fields 12 and 13 added. | New feature | Rig speed, second method (checks change 3) |
| 12 | Joystick centre button back on P1.3 (`analogRead(A3) < 512`), as wired on the application board. Replaces change 4 and the current reading from change 5; field 11 is now sent as 0. | Wiring fix (3 Dec) | LO 1 (joystick button works as wired) |

LO 10 (comment all code) is served by the `CHANGE n` comments and by this file.

**Check with your lecturer about change 1.** LO 9 (gears) is a graded outcome, and LO 1 asks you to read all switch states. Get agreement by email so you have it in writing. Ask early: putting gears back would need two pins, and every pin is now in use (change 11 took the last one, P1.1).

---

## Change 1: gears removed, S1 and S3 pins reused

**Before** (`firmware.cpp`):

```cpp
#define S1 P2_2 //define P2.2 as switch 1
#define S3 P2_3 //define P2.3 as switch 3
```

```cpp
int gearPos = 0;  //integer for gear position
int displayValue[4] = {1, 6, 8, 48}; //array for indicators, and light on the 7seg
```

```cpp
  Serial.print("Gear Position");
```

```cpp
  Serial.print(gearPos);
```

```cpp
  if (digitalRead(S1) == LOW) { //change gear position up using S1
    delay(250); //debounce delay
    gearPos++;//increment
  if (gearPos>4){
    gearPos = 0;
  }
  }
  if (digitalRead(S3) == LOW) { //change gear position down using S3
    delay(250); //debounce delay
    gearPos--;//increment
  if (gearPos<0){
    gearPos = 0;
  }
  }
```

**After** (`ev_msp430.ino`):

```cpp
#define SPEED_IN P2_2 // CHANGE 1+3: P2.2 was switch S1 (gears dropped), now the rig speed pulses (CHANGES.md #1, #3)
#define JS_SEL P2_3 // CHANGE 1+4: P2.3 was switch S3 (gears dropped), now the joystick centre button (CHANGES.md #1, #4)
```

Where `gearPos` and `displayValue[4]` were declared:

```cpp
// CHANGE 1: int gearPos and int displayValue[4] were here, both removed (gears dropped; displayValue was never used) (CHANGES.md #1)
```

Where the gear blocks were, near the end of `loop()`:

```cpp
  // CHANGE 1: the S1/S3 gear up/down code that was here is removed (gears dropped)
```

`gearPos` is gone with the gear code. `displayValue[4]` is not gear code: it was unused code (see "Why" below), and it was removed at the same time as the gear code. The two gear prints are gone (see change 10 for the rest of the print block).

**Why**

- An electric car has no gearbox, so a gear selector would be a pretend feature. You decided to drop it.
- The rig work needs two new digital inputs: the speed pulses (change 3) and the joystick button, which has to move off A3 (change 4). All 16 I/O pins on the chip were already used. Dropping gears frees exactly two: P2.2 and P2.3.
- P2.2 suits the speed input well. It is a Port 2 pin, so it can raise an interrupt on a falling edge. It is also Timer1 input TA1.1, so hardware capture stays possible later if ever needed.
- `displayValue[4]` was never used. Search `firmware.cpp`: the name only appears where it is declared. It was dead code, not part of the gears, and it was removed in the same tidy-up.
- Each gear block had its own `delay(250)`. Removing them takes two of the four 250 ms pauses out of the loop.

**Evidence**

- Pin functions: SLAS735 lists the pins as "P2.2/TA1.1" and "P2.3/TA1.0".
- Energia pin numbers 10 to 13 are P2.2 to P2.5. Energia's pin table labels pin 11 as `/* 11 - P2.3 */`.
- Full pin plan: see "Pin map before and after" at the end of this file.

**How to test it**

1. Remove the application-board wires for S1 (P2.2) and S3 (P2.3) before running the new code. See "Hardware changes" below.
2. Upload (`pio run -t upload`) and open the serial monitor (`pio device monitor -p /dev/cu.usbmodem2103`, 9600 baud). Each line has 14 numbers (12 before change 11) and no gear value.
3. Why the S1 wire must go: S1 shorts P2.2 to ground when pressed. On the speed input that is a falling edge, so each press would add false counts to the rpm field.

---

## Change 2: pull-up loop starts at 11, P2.2 set as a plain input

**Before** (`firmware.cpp`):

```cpp
  for (int pin = 10; pin <= 13; pin++) {    //using a for loop to set the pins to input pullup
    pinMode(pin, INPUT_PULLUP);
  }
```

**After** (`ev_msp430.ino`):

```cpp
  for (int pin = 11; pin <= 13; pin++) { // CHANGE 2: start at 11 (P2.3), P2.2 must not get a pull-up
    pinMode(pin, INPUT_PULLUP);
  }
  pinMode(SPEED_IN, INPUT); // CHANGE 2: plain input with no pull-up, the resistor divider sets the level
```

**Why**

- Energia pins 10, 11, 12 and 13 are P2.2, P2.3, P2.4 and P2.5. The old loop gave all four switches (S1, S3, S4, S2) an internal pull-up. A switch that shorts to ground needs a pull-up so it reads HIGH when it is not pressed.
- P2.2 is now the speed input. The Feedback 33-002 manual says the rig's speed outputs on its 34-way socket are 0 to 5 V square waves "from trigger circuits". Whether the cable you use (cut off the sensor board) carries those outputs or the raw sensor signals is not yet confirmed: change 3, "How to test it", step 8 gives the meter check. A 0 to 5 V output reaches P2.2 through a resistor divider: 15 kΩ from the rig, 27 kΩ to ground. The divider alone sets the pin voltage. If the lab shows the output is open-collector, the divider is replaced by a 10 kΩ pull-up to VCC, and P2.2 still has no internal pull-up.
- The internal pull-up is 20 to 50 kΩ. With the worst case of 20 kΩ in place, it lifts the divider's "low" level to about 1.07 V (3.29 V × 9.64 kΩ / 29.64 kΩ, where 9.64 kΩ is the 15k and 27k in parallel).
- The chip only guarantees to see a falling edge when the pin drops below its lower threshold. That threshold scales with VCC (0.25 to 0.55 × VCC), so at 3.29 V it can be as low as 0.82 V. A "low" of 1.07 V may never count as low, so edges would be missed and the rpm would read low.
- `attachInterrupt` does not change the pull-up or the pin direction. So the pull-up has to be turned off on purpose. The loop now starts at 11, and `pinMode(SPEED_IN, INPUT)` makes P2.2 a plain input.
- The order matters. `pinMode` runs before `attachInterrupt` (change 3). Writing a port's direction or output registers after its interrupt is armed can set a stale interrupt flag, which would give one false count.
- P2.3 (the joystick button, change 4), P2.4 (S4) and P2.5 (S2) still get their pull-ups from the loop.

**Evidence**

- Pull-up resistance 20 to 50 kΩ, falling threshold VIT- 0.25 to 0.55 × VCC (0.82 V minimum at 3.29 V): SLAS735.
- VCC is 3.29 V on this board: see change 6.
- Stale flag when port registers are written after arming: SLAU144, section 8.2.7.1.
- `attachInterrupt` touches neither the pull-up (REN) nor the direction (DIR) register: Energia `wiring_digital.c`.

**How to test it**

1. Build the 15k/27k divider on P2.2. Leave the rig input of the divider unconnected.
2. Measure P2.2 to GND with a multimeter. It should be about 0 V. If the pull-up were still on, the pin would sit well above 0 V.
3. The rpm field (field 10) must read 0. This shows the 27 kΩ holds the pin low and there are no noise counts. (Before the divider is fitted, P2.2 floats. In the 4 Nov bench test, with the old S1 wire still on P2.2, rpm showed stray values of 120 to 1440 while the joystick was moved. Ignore rpm until the divider is in.)
4. Optional 5 V check. Easiest source: the LaunchPad's own USB 5 V, if your board has a pin or test point marked 5V or VBUS near the USB connector (check the silkscreen; if nothing is marked, use a separate supply). It already shares GND, and it is only live when the board is powered, so it cannot back-feed P2.2. Unplug the USB before you connect the lead from that point to the 15k end, then plug it back in to measure. If you use a separate 5 V supply instead: with everything off, join its negative to LaunchPad GND and its positive to the 15k end of the divider. Plug in the LaunchPad USB first, then switch on the 5 V. Measure P2.2 to LaunchPad GND: about 3.21 V. Do not go above 5.5 V: that gives 3.54 V, only 0.05 V under the pin's 3.59 V limit (VCC + 0.3 V). Switch the 5 V off before you unplug the USB. Never leave 5 V on the divider while the LaunchPad is unpowered, because it feeds the chip through P2.2's protection diode.

---

## Change 3: speed sensor on P2.2

**Before**: nothing. This is new code.

**After** (`ev_msp430.ino`):

```cpp
#define SLOTS 8 // CHANGE 3: marks per revolution on one track of the rig's disc - 8 per the Feedback 33-100 manual, count them in the lab to confirm (CHANGES.md #3)
// ... #define VCC_MV (change 6), TACHO_IN, TACHO_DIV, TACHO_MV_PER_1000RPM (change 11) ...
volatile unsigned int pulseCount = 0; // CHANGE 3: pulses counted by countPulse(), volatile because the interrupt changes it
unsigned long lastSend = 0; // CHANGE 3: time in ms when the last line was sent (start of the 500 ms window)
// ... lastDuty, lastBrake (change 9) ...
void countPulse() { // CHANGE 3: interrupt routine, runs on every falling edge on P2.2
  pulseCount++; // CHANGE 3: add one pulse - nothing else, so it is over quickly
}
```

In `setup()`:

```cpp
  attachInterrupt(SPEED_IN, countPulse, FALLING); // CHANGE 3: call countPulse() on every high-to-low edge
  // ... pinMode(P1_1, INPUT) (change 11) ...
  lastSend = millis(); // CHANGE 3: first 500 ms window starts at the end of setup
```

At the end of `loop()`:

```cpp
  unsigned long now = millis(); // CHANGE 3: time now in ms
  unsigned long elapsed = now - lastSend; // CHANGE 3: ms since the last line was sent
  if (elapsed >= 500) { // CHANGE 10: send one line every 500 ms
    noInterrupts(); // CHANGE 3: stop countPulse() changing pulseCount while it is copied
    __no_operation(); // CHANGE 3: wait one instruction, the MSP430 only disables interrupts after the next instruction
    unsigned int pulses = pulseCount; // CHANGE 3: copy the pulses counted in this window
    pulseCount = 0; // CHANGE 3: next window counts from zero
    interrupts(); // CHANGE 3: let countPulse() run again
    lastSend = now; // CHANGE 3: next window starts now
    long rpm = (unsigned long)pulses * 60000 / ((unsigned long)SLOTS * elapsed); // CHANGE 3: pulses -> revs, per ms -> per minute
```

**Why**

The rig (Feedback 33-100) has a silver brake disc on the motor shaft, with two tracks of black marks. Two reflective sensors (D1 and D2 on the sensor board) look at the two tracks. Each sensor gives one pulse each time a mark passes. Count the pulses over a known time and you have the speed.

*What the manual says about the disc.*
- The Feedback 33-002 manual describes the speed outputs as "two-phase, 0-5V square waves at 8 cycles per revolution". So each track gives 8 pulses per turn, and `SLOTS` is 8. Count them in the lab to confirm (step 8 below).
- "Two-phase" (quadrature) means the two tracks are a quarter of a cycle (90°) apart. Comparing them would show the direction. Only one track is needed for speed, so the second is not used.
- The disc is the eddy-current brake disc (the brake magnet sits over its edge). It is on the motor shaft. The motor drives the output shaft through a 32:1 reduction. So the optical rpm (this change), the tacho rpm (change 11) and a handheld tachometer on the motor shaft or the disc all measure **motor-shaft speed**. Output-shaft speed is motor speed ÷ 32.

*Why an interrupt, not `digitalRead` in the loop.*
- At the 490 Hz test frequency a new pulse arrives every 2.04 ms. At 50% duty each half of the pulse lasts about 1 ms.
- The loop is far slower than that. It does six `analogRead` calls (about 77 µs each, about 0.46 ms in total), sends a serial line that blocks for up to about 44 ms every 500 ms (a 58-character line, less the 16 characters the transmit buffer takes at once), and stops for `delay(250)` whenever an indicator switch is held. The code runs correctly either way, because rpm is worked out from the measured elapsed time.
- A loop that checked the pin once per pass would miss most pulses. An interrupt runs `countPulse()` the moment the edge happens, whatever the loop is doing, even during `delay()`.
- `FALLING` means the high-to-low edge. One edge per slot gives one count per slot.

*Why `countPulse()` only does `pulseCount++`.*
- Port 2 has one interrupt for all eight pins. Energia's handler checks each pin, calls your function, and only then clears that pin's flag (`intFuncP2[i](); ... P2IFG &= ~BV(i);`).
- An edge that arrives while your function is still running is therefore lost. A one-line function keeps that window as short as possible.
- Never call `Serial` from an interrupt. The serial transmit buffer is 16 bytes and is emptied by the transmit interrupt, which cannot run while you are inside another interrupt, so `Serial.print` can wait for ever (Energia issue #228).

*Why `volatile`.*
- `pulseCount` is changed by the interrupt, outside the normal flow of `loop()`. The compiler cannot see that.
- Without `volatile`, the compiler is allowed to keep a copy of `pulseCount` in a CPU register and never read the real variable again, so `loop()` might never see the counts.
- `volatile` tells the compiler to read and write the real memory location every time.
- `unsigned int` (16 bits, up to 65,535) is enough. The count over 500 ms is at most a few thousand.

*Why interrupts are switched off while the counter is copied.*
- Copying and clearing the counter takes two steps: read it, then set it to 0.
- If a pulse arrived between those two steps, the interrupt would add 1 and the next line would set it straight back to 0. That pulse would be lost.
- `noInterrupts()` holds off the interrupt for the two lines. A pulse that arrives in that time is not lost: its flag stays set and `countPulse()` runs as soon as `interrupts()` is called.
- Nothing else goes inside this section. `Serial` would wait for ever (see above). `analogRead` switches interrupts back on inside itself, which would undo the protection.

*Why the `__no_operation()` (NOP).*
- On the MSP430 the instruction that disables interrupts (DINT) only takes effect after the next instruction. An interrupt can still slip in during that next instruction.
- Without the NOP, that next instruction would be the read of `pulseCount`, so the protection could fail on exactly the line it is meant to protect.
- The NOP is a "do nothing" instruction that uses up that one unprotected slot.

*Why the real elapsed time is used, not 500.*
- `if (elapsed >= 500)` means "at least 500 ms". The real gap is often longer: the serial send, the `analogRead` calls and especially a held indicator (`delay(250)`) all stretch the loop.
- The formula divides by `elapsed`, the real number of milliseconds, so the speed stays correct even when a window runs long.
- `millis()` is read once into `now`, just before the critical section, and the same `now` starts the next window. No time is lost between windows.

*The rpm formula, worked through.*

rpm = pulses × 60000 / (SLOTS × elapsed)

- pulses / elapsed = pulses per millisecond.
- × 60000 = pulses per minute (60 s × 1000 ms).
- / SLOTS = revolutions per minute, because one revolution gives SLOTS pulses.

Home test numbers (P1.6 PWM at 490 Hz jumpered into P2.2, `SLOTS 8`):

- 490 Hz × 0.5 s = 245 pulses in a 500 ms window.
- 245 × 60000 = 14,700,000.
- 8 × 500 = 4,000.
- 14,700,000 / 4,000 = **3,675**.
- If the window ran 501 ms: 245 × 60000 / (8 × 501) = 3,667 (the fraction is dropped).
- The test pretends the 490 Hz PWM is a disc with 8 marks, so 3,675 is not a real speed. It only checks the counting and the maths. (With the old `SLOTS 1` the same test gave 29,400, which is 8 times more.)

Why the casts to `unsigned long`: on the MSP430 an `int` is 16 bits, so the largest `int` is 32,767. 245 × 60000 is already 14,700,000. Casting to `unsigned long` (32 bits, up to 4,294,967,295) before multiplying stops the sum wrapping. Even the largest possible count, 65,535 pulses, gives 65,535 × 60000 = 3,932,100,000, which still fits. Divided by 8 × 500 that gives 983,025. That is far beyond the 32,767 limit of an `int`, so the result is kept and sent as a `long` (see change 10).

*Resolution.* One extra pulse in a 500 ms window changes the result by 60000 / (SLOTS × 500) = 60000 / (8 × 500) = **15 rpm**. At about 2,500 rpm (the Feedback 33-002 manual's figure with ±8 V into the power amplifier; about 2,000 rpm on PWM drive) one step is 0.6% (0.75% at 2,000 rpm). So 500 ms is kept. If you ever want finer steps, change the `500` in `if (elapsed >= 500)` to `1000`. That halves the step to 7.5 rpm. The formula needs no change because it uses `elapsed`. Lines will then come once a second instead of twice.

*Accuracy.* `millis()` counts in 1 ms steps, so a 500 ms window has about ±0.2% timing error. The real limit is the chip's internal oscillator (DCO), which drives both `millis()` and the PWM: ±3% from 0 to 85 °C, ±6% worst case.

**Evidence**

- DINT takes effect one instruction late: SLAU144. Interrupt latency 5 or 6 cycles, return (RETI) 5 cycles: SLAU144.
- Flag cleared after the callback: Energia `wiring_digital.c` Port 2 handler.
- `analogRead` re-enables interrupts while it waits for the conversion: Energia `wiring_analog.c`.
- Serial transmit buffer waits on the transmit interrupt: Energia issue #228.
- 490 Hz PWM: Energia `wiring_analog.c`, `analog_period = F_CPU/490` = 32653, so 16 MHz / 32654 = 489.99 Hz.
- Host-harness check of the formula: 245 pulses, 1 slot, 500 ms gives 29400; 501 ms gives 29341; 100 pulses, 20 slots, 750 ms gives 400. With 8 slots (worked by hand with the same integer formula, not in the harness): 245 × 60000 / (8 × 500) = 3675, and / (8 × 501) = 3667.
- 8 cycles per revolution per track, two-phase, 0 to 5 V, brake disc on the motor shaft, 32:1 to the output shaft, about 2,500 rpm with ±8 V into the power amplifier (about 2,000 rpm on PWM drive): Feedback 33-002 manual, appendix B.
- The maximum interrupt rate the chip can handle has not been measured. It does not matter here: 8 marks at 2,500 rpm is about 333 pulses a second, and even 60 slots at 4000 rpm would only be 4 kHz.

**How to test it** (do this at home before Thursday 5 Nov)

1. Remove the J7 jumper for LED D2 (P1.6).
2. Build the 15k/27k divider on P2.2. Jumper P1.6 straight to P2.2 (the divider's output node), with the 27k still fitted. Do not feed P1.6 through the 15k: 3.29 V through the divider gives only about 2.11 V, which is below the 2.47 V worst-case high threshold, so it is not a guaranteed high.
3. Fix the duty in the code. This is required for the 245-count check. Add a temporary line `duty = 128;` on the line after the duty `if`/`else` block (just before `if (duty != lastDuty)`), upload, and read the rpm field. Then change it to `duty = 64;` and `duty = 192;`, re-uploading each time. Remove the line when you have finished.
   - Why not hold the duty with the joystick: ADC noise makes `duty` flip between two neighbouring values, even with the stick held still. Each change calls `analogWrite()`, which briefly drops P1.6 to a plain output (Energia `wiring_analog.c` calls `pinMode`, which clears the pin's function-select bit). Each drop can add an extra falling edge on P2.2, so a joystick-held duty gives a count that is too high and drifts. It is not valid for the exact count.
   - The joystick is still fine for a rough check that the rpm field moves.
4. Expected, with `SLOTS 8`: the rpm field reads about 3,675 (245 ±1 pulses, so ±15 rpm) at every fixed duty. A count that is about double, or that creeps up, points to the `analogWrite` glitch (change 9) or double counting.
5. With the temporary line removed, the joystick is fine for this step: stick centred (duty 0) and fully up (duty 255) must read 0. At 0 and 255 Energia holds the pin steady low or high with plain `digitalWrite` levels, and nothing is rewritten while the value stays put, so there are no edges.
6. Remove the jumper. The field must read 0.
7. This test checks the counting and the maths. It does not check clock accuracy, because the PWM and `millis()` share the same oscillator, so any error cancels out. Check against the rig's tacho in the lab.
8. In the lab, find the speed signal and confirm `SLOTS`:
   - Easiest, if the technician has a breakout for the rig's 34-way socket: the Feedback 33-002 manual puts the two speed tracks on pin 8 (0°) and pin 7 (90°), and 0 V on pin 21. Take pin 8 (or 7) through the 15k/27k divider to P2.2, and pin 21 to LaunchPad GND.
   - If you use the cable cut off the sensor board: its wires are brown, red and orange into a 4-way white plug, plus a black wire. What each wire does is **not confirmed**. A likely guess is red = + supply, black = 0 V, brown and orange = the two outputs, but check it with a meter first, with the rig off and the cable unplugged:
     1. Diode test every pair of wires, both ways round. An LED shows about 1.0 to 1.3 V one way only.
     2. Bench supply at 5 V with a 30 mA current limit, + to red, − to black. 5 to 40 mA means the board has its own LED resistors. If it hits the limit there is no resistor: add 220 Ω in series.
     3. Meter between brown and black, nothing else connected. Turn the disc slowly. If it swings between 0 and 5 V on its own, it is a driven output: use the 15k/27k divider into P2.2. If it stays near 0 V or floats, it is open-collector: use a 10 kΩ pull-up to the LaunchPad 3.3 V, straight into P2.2, with no divider.
     4. Do the same for orange.
     5. Count the swings in one turn of the disc. That number is `SLOTS`. Expect 8.
   - If the count is not 8, change `SLOTS` and reflash. Then check field 10 against the handheld tachometer and against field 13 (change 11).

---

## Change 4: joystick centre button moved to P2.3

> **Replaced by change 12 (3 Dec).** The application board keeps the joystick SEL wire on P1.3 and S3 on P2.3, as in the brief, so the button is read on P1.3 again.

**Before** (`firmware.cpp`):

```cpp
  int JS_Centre = analogRead(A3); // assign the input from the joystick centre button
```

**After** (`ev_msp430.ino`):

```cpp
#define JS_SEL P2_3 // CHANGE 1+4: P2.3 was switch S3 (gears dropped), now the joystick centre button (CHANGES.md #1, #4)
```

```cpp
  int JS_Centre = (digitalRead(JS_SEL) == LOW); // CHANGE 4: joystick button is now a switch on P2.3, 1 = pressed
```

**Why**

- The rig needs two analogue inputs: the motor current (change 5) and the tacho (change 11). Only two analogue pins were not doing a brief job: A3 (the joystick button) and A1 (P1.1, the unused receive pin). The others are taken: A0 light sensor, A4 and A5 joystick, A7 LM35, P1.2 serial transmit, P1.6 motor PWM. So both A1 and A3 are used, and the button moves to a digital pin.
- The button is on or off. It does not need an analogue input. An `analogRead` of a switch gives a number from 0 to 1023 rather than a clear pressed or not pressed.
- P2.3 was freed by change 1. It gets an internal pull-up from the loop (change 2 starts it at pin 11, which is P2.3). The button shorts the pin to ground, so LOW means pressed.
- `(digitalRead(JS_SEL) == LOW)` is a comparison. In C a comparison gives 1 when true and 0 when false. So `JS_Centre` is 1 when pressed and 0 when released, which is what the dashboard expects.
- P2.3 is also Timer1 pin TA1.0 in hardware, but nothing uses that. Energia marks P2.3 as `NOT_ON_TIMER`, and `pinMode` clears the pin's function-select bit, so it acts as a plain digital pin.
- The button is read and sent to the dashboard. It does not start or stop anything (see "Things deliberately not changed").

**Evidence**

- "P2.3/TA1.0": SLAS735.
- `NOT_ON_TIMER, /* 11 - P2.3 */`: Energia pin table. `pinMode` clears the select bit: Energia `wiring_digital.c`.

**How to test it**

1. Move the joystick SEL wire from P1.3 to P2.3, and remove the S3 wire from P2.3 (see "Hardware changes").
2. Field 0 reads 0 with the button released and 1 while it is held.
3. Pressing the button must not change field 11 (current). If it does, the SEL wire is still on P1.3.

---

## Change 5: rig motor current on A3 (P1.3)

> **Replaced by change 12 (3 Dec).** P1.3 is the joystick button again, so the current is no longer read and field 11 is sent as 0. The rig current input was never connected; on 3 Dec the motor current was read on the bench supply display instead.

**Before**: nothing. A3 was the joystick button.

**After** (`ev_msp430.ino`):

```cpp
#define CURRENT_IN A3 // CHANGE 5: A3 (P1.3) was the joystick centre button, now the rig motor current (CHANGES.md #5)
```

```cpp
  int currentRaw = analogRead(CURRENT_IN); // CHANGE 5: rig motor current, after the 10k/10k divider
```

```cpp
    long currentmA = (long)currentRaw * VCC_MV * 2 / 1023; // CHANGE 5: pin mV x 2 (divider halves it); 1 V/A, so mV = mA
```

**Why**

- The rig gives a voltage of 1 V per amp of motor current. Reading it lets the dashboard show the current next to speed and duty.
- MSP430 pins must stay below VCC + 0.3 V, with no more than 2 mA through the pin's protection diodes. The rig's output range and polarity are unknown. The rig uses ±15 V rails, so a negative or above-5 V output is possible. The input network protects the pin:
  - 10 kΩ / 10 kΩ divider: halves the voltage (k = 0.5).
  - 1 kΩ in series to P1.3: limits current if the pin is shorted or clamped.
  - 10 µF from P1.3 to GND: filters the PWM ripple (below).
  - BAT54S: clamps P1.3 to VCC and to GND.
  - Together these survive about ±30 V on the rig output.
- The formula, step by step:
  - `currentRaw * VCC_MV / 1023` = millivolts at the pin.
  - × 2 = millivolts at the rig output, because the divider halved it.
  - 1 V per amp means 1 mV per mA, so the result is already in mA.
- One count is 3290 × 2 / 1023 = 6.43 mA. Full scale (raw 1023) is 6.58 A: 6.58 V at the rig output, 3.29 V at the pin.
- `(long)` is needed. `currentRaw * VCC_MV * 2` can reach 1023 × 3290 × 2 = 6,731,340. That is far beyond 32,767, the largest 16-bit `int`, so an `int` sum would wrap and give nonsense.
- The rig motor is driven by 490 Hz PWM, so the current signal will probably ripple at 490 Hz. One `analogRead` takes about 77 µs, so it catches one instant of a 2.04 ms cycle. The 10 µF capacitor with the network's roughly 6 kΩ source gives a time constant of about 60 ms. Ripple at the pin is about 0.85% of the chopped swing, peak to peak. That is about ±2 counts for a 3 A signal chopped on and off (1.5 V at the pin), and about ±4 counts (±28 mA) for a full-scale 6.58 A chop. It still responds well within one 500 ms line. 100 nF would not be enough. 1 µF gives ten times the ripple: about ±20 counts at 3 A, ±43 at full scale.
- Three rules for P1.3:
  - Never call `pinMode` on P1.3. An internal pull-up there (20 to 50 kΩ) against the network's 6 kΩ source would add between about 0.35 V and 0.76 V of offset, and the exact value is unknown. The code only calls `analogRead(A3)`.
  - P1.3 is also wired to the LaunchPad's own push button (called S1 on the G2ET; S2 on the G2ET is reset). The button shorts the pin to ground. Never press it once the current network is connected: the reading drops to 0. The 1 kΩ in series limits the current, so a press does no harm. Do not confuse it with the application board's switches S1 (the old gear-up wire on P2.2) and S2 (P2.5, right indicator).
  - The G2ET fits **R6, a 47.0 kΩ pull-up from P1.3 to 3.3 V**, for that button. C12 (1000 pF) on the same pin is not fitted. R6 must be dealt with, see below.

*What R6 does to the reading.*
- The network looks like a 6 kΩ source to the pin: the 10k/10k divider is 5 kΩ, plus the 1 kΩ series resistor. R6 pulls against it from 3.29 V.
- Pin voltage = 0.887 × (rig volts / 2) + 0.37 V. The 0.887 is 47 / (47 + 6). The 0.37 V is 3.29 V × 6 / (47 + 6).
- At 0 A the pin sits at 0.37 V, raw about 116, so the firmware reports about 746 mA when no current flows. The slope reads 11% low. Full scale is still 6.58 A.
- Bench evidence (4 Nov): with the joystick SEL wire still on P1.3 and nothing pressing it, A3 read 1021 to 1023 (field 11 about 6573 mA). R6 held the pin high.
- Fix (a), preferred: **remove R6**. It is a small 0603 resistor next to the P1.3 button. The button is not used, so nothing is lost.
- Fix (b): keep R6 and do a two-point calibration in the lab: true mA = (reported mA − offset) / 0.887. Measure the offset with 0 A flowing rather than trusting the 746.

**Evidence**

- VCC + 0.3 V and ±2 mA diode current: SLAS735 absolute maximum ratings.
- R6 47.0 kΩ pull-up on P1.3 fitted, C12 1000 pF not fitted ("DNP"): SLAU772 schematic, "Pushbuttons" sheet.
- VCC 3.29 V, so `VCC_MV` 3290: see change 6.
- About 77 µs per `analogRead` (64 µs sample plus 13 µs convert): Energia `wiring_analog.c` sets a 64-clock sample time on a roughly 1 MHz ADC clock. Its own comment adds these up wrongly as "64 + 13 = 67 us".
- The formula worked by hand with `VCC_MV 3290` and C integer division (it drops the fraction, as the firmware does): raw 0 gives 0 mA, raw 1 gives 6 mA, raw 71 gives 456 mA, raw 511 gives 3286 mA, raw 1023 gives 6580 mA.

**How to test it** (at home, before the lab)

The numbers below assume R6 has been removed. Steps 2 and 3 also give the figure with R6 still fitted. Steps 4 and 5 only work with R6 removed. With R6 fitted, step 4 will not match the meter, and step 5 reads about raw 343 / 2206 mA at duty 128 and raw 230 / 1479 mA at duty 64.

1. Build the network. `VCC_MV` is already 3290 (change 6). Decide about R6 first: remove it, or plan the two-point calibration.
2. Network input to GND: field 11 should be 12 mA or less (raw 0 to 2; the firmware drops the fraction, so 2 × 6580 / 1023 = 12.9 is sent as 12). About 746 mA (raw about 116) means R6 is still fitted.
3. Network input to LaunchPad VCC (3.29 V): the pin sees 1.645 V, raw 511 or 512, field 11 about 3290 mA (3286 or 3293). With R6 fitted: the pin sees about 1.83 V, raw about 569, field 11 about 3659 mA.
4. Put a potentiometer between VCC and GND and feed its wiper into the network. Measure the network input with a multimeter. Field 11 should match the meter's volts × 1000 to within about 2%.
5. Filter check: feed the P1.6 PWM into the network input. Duty 128 should give raw about 256 ±3 (field 11 about 1650 mA). Duty 64 should give raw about 128 (about 823 mA). A steady, linear result shows the 10 µF averages a 490 Hz chopped signal.
6. In the lab, early: measure the rig current output's maximum and polarity, and check it moves when the TIP121 drives the motor. If the rig's sense point is inside its own amplifier, it may read 0 with external drive. The fall-back is a 0.47 Ω 2 W shunt in the TIP121 emitter, fed through the 1 kΩ and 10 µF into P1.3 (0.47 V/A). The scale in the `currentmA` line would then change, and the reading would be average current × duty, because the freewheel current bypasses the shunt.

---

## Change 6: VCC_MV and the temperature scale

**Before** (`firmware.cpp`):

```cpp
  analogReference(DEFAULT); // sets Vref to default of 3.3V
```

```cpp
  float Temp = tempSensor * 0.322;  //convert the pwm value from the tempsensor to celsius
```

**After** (`ev_msp430.ino`):

```cpp
#define VCC_MV 3290 // CHANGE 6: LaunchPad VCC in millivolts (ADC full scale) - 3290 measured on this MSP-EXP430G2ET on 4 Nov with the chip's internal 2.5V reference (CHANGES.md #6)
```

```cpp
  analogReference(DEFAULT); // CHANGE 6: sets Vref to VCC, which is 3.29V on this LaunchPad (VCC_MV)
```

```cpp
    long tempTenths = (long)tempSensor * VCC_MV / 1023; // CHANGE 6: pin mV; LM35 is 10 mV per degree, so mV = tenths of a degree
```

**Why**

**This is not a bug fix on this board.** Your original `Temp = tempSensor * 0.322` was correct for the MSP-EXP430G2ET, because its VCC really is 3.3 V. The change is kept for the reasons below.

*What the reference is.*
- `analogReference(DEFAULT)` makes the top of the ADC range equal to VCC, the chip's supply. A reading of 1023 means "VCC", whatever VCC is.

*What VCC is on this board.*
- TI's guide for the G2ET says the on-board regulator (U101, a TPS73533 3.3 V regulator) "regulates this power rail to 3.3 V for eZ-FET operation and 3.3 V to the target side". The "target" is the MSP430.
- Measured on 4 Nov by the MSP430 itself: **3290 mV** (3289 to 3292 over 11 readings). Method: ADC channel 11 gives VCC / 2. It was read against the chip's internal 2.5 V reference (`analogReference(INTERNAL2V5)`, `analogRead(128 + 11)`), averaged 16 times, and converted with VCC mV = raw × 2 × 2500 / 1023. This was a one-off test sketch, not part of the firmware.
- Cross-check: the same channel 11 read against VCC gave 511, which is half scale, as it should be.
- 3290 mV agrees with the 3.3 V regulator to within 0.3%. The internal reference has its own tolerance, so a multimeter check is still worthwhile, but not required.

*Why the old factor was right.*
- The old factor 0.322 most likely came from 3300 mV / 1024 counts = 3.22 mV per count, then 10 mV per °C for the LM35, giving 0.322 °C per count.
- With the measured VCC: 3290 / 1023 / 10 = 0.3216 °C per count. The code's 0.322 and 0.3216 are about 0.1% apart (0.0004 °C per count). At room temperature (raw 56) that is about 0.02 °C, far less than one count (0.32 °C). Even at the LM35's 150 °C maximum (raw about 466) it is about 0.19 °C, still under one count.

*Why the change is still kept.*
1. The transmit array (change 10) holds whole numbers (`long`). Temperature is sent as whole tenths of a degree (180 means 18.0 °C) instead of a `float`.
2. The current maths (change 5) needs the same supply value. `VCC_MV` keeps it in one place, used by both lines.
3. The MSP430 has no floating-point hardware. A `float` multiply is done slowly in software. Integer maths avoids that.
4. If the code is ever run on a different supply, only `VCC_MV` has to change. On the older MSP-EXP430G2 Rev 1.5, which has a fixed 3.6 V supply (SLAU318), `VCC_MV` would be 3600.

*The new line, step by step.*
- The LM35 gives 10 mV per °C. So the pin voltage in mV is the temperature in tenths of a degree.
- `tempSensor * VCC_MV / 1023` is the pin voltage in mV, so it is already tenths of a degree.
- `(long)` is needed because `tempSensor * VCC_MV` can reach 1023 × 3290 = 3,365,670, far beyond 32,767, the largest 16-bit `int`.
- Resolution: one count is about 3.2 mV, so about 0.32 °C.
- Dividing by 1023 or by 1024 makes less than 0.1% difference. This code uses 1023 everywhere.
- The old comment also called the value a "pwm value". It is an ADC reading. That line is now replaced.

**Worked example** (bench test, 4 Nov, on this board):

| Step | Value |
|---|---|
| ADC reading from the LM35 | 56 |
| Old code: 56 × 0.322 | **18.03 °C** |
| New code: 56 × 3290 / 1023 = 180 tenths | **18.0 °C** |

Same answer. The new code drops the fraction of a tenth (180.1 becomes 180).

**Why `analogReference` stays at DEFAULT** (only the comment changed):
- The joystick and the light sensor are potentiometer and divider circuits fed from VCC. Their readings are a fraction of VCC, so a VCC reference is the right one for them. The 550, 500 and 220 thresholds depend on it.
- `analogReference` is global in Energia. The internal 2.5 V reference would cut off the top 24% of the joystick and light-sensor range at 1023 (2.5 V is 76% of 3.29 V).
- The internal 2.5 V reference is not trimmed (2.35 to 2.65 V). It was fine for a one-off check of VCC, which agreed with the 3.3 V regulator, but it is not more accurate than VCC as the everyday reference.
- An external reference would need P1.4, which is the joystick up/down pin.

**LM35 limitation.** The LM35 is powered from LaunchPad VCC (3.29 V), which is below its 4 V minimum supply. Its output stays under 1.5 V either way, so the ADC is safe. Note this in the report, or power it from 5 V if one is available.

**Bench observation (not a code problem).** In the 4 Nov test the temperature wandered between 17.0 and 19.6 °C at rest (±4 counts). It jumped to 34.4 °C on the two lines where the motor duty was 247 (stick fully up), and was a normal 18 to 19 °C at duty 197 and below. The code cannot do that.

- What was wired: the TIP121 on P1.6, through the 1 kΩ base resistor, was switching the small kit motor. The kit motor was powered from the LaunchPad's 5 V (USB).
- Why that explains it: the motor current, and the noise from its brushes, flowed in the same ground and USB supply as the LM35 and the ADC. Near full duty that current is largest, so the A7 reading was pushed up.
- At home: power the kit motor from a separate supply. Join its negative to the LaunchPad GND at one point only, the TIP121 emitter. A flyback diode is already fitted across the kit motor; keep it.
- In the lab: the rig motor runs from its own 24 V supply, and the star ground at the TIP121 emitter (see "Hardware changes") keeps its current out of the LaunchPad ground.
- The LM35 datasheet's output RC (for example 75 Ω and 1 µF) or averaging could also help. Report this as a limitation.

**Evidence**

- 3.3 V target supply, regulator U101 TPS73533: SLAU772, section 2.3.1.
- 3290 mV measured by the MSP430 on 4 Nov (method above). ADC channel 11 is (VCC − VSS) / 2: SLAU144, ADC10 chapter.
- DEFAULT reference is VCC (SREF_0): Energia `wiring_analog.c`.
- Bench, 4 Nov: raw 56 gave 18.03 °C with the old firmware and 180 (18.0 °C) with the new.

**How to test it**

1. Optional: measure across the LaunchPad VCC and GND pins with a multimeter. If it differs from 3.29 V, put the meter reading in mV into `VCC_MV` and reflash.
2. Measure the LM35 output pin with the multimeter. Field 5 should match the meter's mV reading to within about 4 (one count is about 3.2 mV).
3. Compare field 5 / 10 with a room thermometer, with the motor stopped. It should read the same as the old firmware did on this board.

---

## Change 7: motor duty scaled with map()

**Before** (`firmware.cpp`):

```cpp
  if (JS_U_D > 550) { //control the motor using the inputs from the joystick
    analogWrite(Motor, JS_U_D );
  } else {
    analogWrite(Motor, 0);
  }
```

**After** (`ev_msp430.ino`):

```cpp
  int duty; // CHANGE 7: motor duty, 0 (off) to 255 (fully on)
  if (JS_U_D > 550) { // control the motor using the inputs from the joystick
    duty = map(JS_U_D, 550, 1023, 0, 255); // CHANGE 7: scale 550-1023 to the 0-255 that analogWrite expects
  } else {
    duty = 0; // CHANGE 7: stick not pushed up, motor off
  }
```

(The `analogWrite` that follows is shown in change 9.)

**Why**

`analogWrite` expects 0 to 255. The old code gave it the raw joystick value, 551 to 1023. Energia does not clamp values above 255, so the duty came out wrong. The duty is set by a timer, and here is how it went wrong, step by step.

1. **The timer.** Energia runs Timer A0 in "up mode" from the 16 MHz clock. It counts 0, 1, 2 … up to `TA0CCR0`, then starts again at 0. Energia sets `TA0CCR0 = 32653`, so one cycle is 32,654 counts: 16,000,000 / 32,654 = 489.99 Hz.
2. **Reset/set mode.** The output is set high when the count restarts at 0. It is reset low when the count reaches `TA0CCR1`. So the output is high for `TA0CCR1` counts out of 32,654. That fraction is the duty.
3. **Turning 0-255 into a count.** Energia works out `PWM_DUTY(x) = x * 32653 / 255` and writes it into `TA0CCR1`. For x = 128: 128 × 32653 / 255 = 16,390, and 16,390 / 32,654 = 50.2%. Correct.
4. **The 16-bit register.** The sum is done in 32 bits, so it is correct. But `TA0CCR1` is a 16-bit register. It can only hold 0 to 65,535. Anything bigger loses its top bits, which is the same as subtracting 65,536.
5. **x = 551:** 551 × 32653 / 255 = 70,556. That does not fit. 70,556 − 65,536 = 5,020. 5,020 / 32,654 = **15.4%**. So the motor jumped from off straight to 15.4% the moment the stick passed 550.
6. **x = 650:** 83,233 − 65,536 = 17,697, which is **54.2%**.
7. **x = 767:** 98,215 − 65,536 = 32,679. That is bigger than `TA0CCR0` (32,653). The counter goes back to 0 as soon as it reaches 32,653, so it never reaches 32,679 and the output is never reset low. It stays high: **100%**.
8. **x = 767 to 1023:** every value lands above 32,653 after the wrap, so all give 100%.

So the old motor ramped from 15.4% to 100% over the first 216 counts of stick travel above 550 (551 to 766), then sat at 100% for the remaining 257 counts (767 to 1023). 216 + 257 = all 473 values from 551 to 1023. The duty sent to the dashboard could not have been reported honestly either.

`map(JS_U_D, 550, 1023, 0, 255)` stretches 550-1023 onto 0-255 in a straight line, so the duty now rises evenly over the whole travel. `duty / 255` is the real on-time. `constrain()` is not needed: the `if (JS_U_D > 550)` branch already keeps the input in 551 to 1023, so the output stays in 0 to 255.

**Before and after** (host-harness output; old `TA0CCR1` worked out from the Energia formula above):

| JS_U_D | Old `TA0CCR1` after wrap | Old real duty | New `duty` | New real duty |
|---|---|---|---|---|
| 551 | 5,020 | 15.4% | 0 | 0.0% |
| 600 | 11,294 | 34.6% | 26 | 10.2% |
| 650 | 17,697 | 54.2% | 53 | 20.8% |
| 700 | 24,099 | 73.8% | 80 | 31.4% |
| 750 | 30,502 | 93.4% | 107 | 42.0% |
| 766 | 32,551 | 99.7% | 116 | 45.5% |
| 767 | 32,679 (above 32,653) | 100.0% | 116 | 45.5% |
| 800 | above 32,653 | 100.0% | 134 | 52.5% |
| 900 | above 32,653 | 100.0% | 188 | 73.7% |
| 1023 | above 32,653 | 100.0% | 255 | 100.0% |

**Shared timer channel.** P1.6 (motor) and P2.6 (brake light) both use the same timer output, TA0.1, with the same `TA0CCR1`. They can never have different duties at the same time. The 500-550 dead band (change 8) keeps them apart: the motor is only non-zero above 550 and the brake only below 500. `analogWrite(pin, 0)` disconnects that pin from the timer and drives it low, so only one pin carries the PWM. P1.2 is on TA0.1 too, but it is the serial TX pin, so never `analogWrite` it.

**Evidence**

- Energia `wiring_analog.c`: `#define PWM_PERIOD analog_period // F_CPU/490`, `#define PWM_DUTY(x) ( (unsigned long)x*PWM_PERIOD / (unsigned long)analog_res )`, `TA0CCR0 = PWM_PERIOD;`, `TA0CCTL1 = OUTMOD_7; // reset/set`, `TA0CCR1 = PWM_DUTY(val);`.
- Host harness: "OLD motor" and "NEW motor" tables, all checks passed.

**How to test it**

1. Watch field 8 while you push the stick up slowly from centre. It should rise smoothly from 0 to 255 over the whole travel, reaching 255 only at full up.
2. If you have a scope, put it on P1.6. The high time as a fraction of the 2.04 ms period should match field 8 / 255.
3. On the rig, motor speed should keep rising all the way to full stick. With the old firmware it reached full speed at about JS_U_D = 767, just under halfway up, with more than half of the upward travel still left.

---

## Change 8: brake light scaled with map()

**Before** (`firmware.cpp`):

```cpp
  if (JS_U_D < 500) {
    analogWrite(BL, JS_U_D);
  } else {
    analogWrite(BL, 0);
  }
```

**After** (`ev_msp430.ino`):

```cpp
  int brake; // CHANGE 8: brake light brightness, 0 (off) to 255 (full)
  if (JS_U_D < 500) {
    brake = map(JS_U_D, 500, 0, 0, 255); // CHANGE 8: further down = brighter (500 -> 0, 0 -> 255)
  } else {
    brake = 0; // CHANGE 8: stick not pulled down, brake light off
  }
```

(The `analogWrite` that follows is shown in change 9.)

**Why**

The old brake code had two faults: it was the wrong way round, and it saturated.

- **Inverted.** Pulling the stick down makes `JS_U_D` smaller. The old code used `JS_U_D` directly as the brightness, so pulling harder made the light dimmer. Fully down (0) is caught by Energia's "value 0 means off" rule, so the light went out completely at full brake.
- **Saturated.** For 256 to 499 (a light pull), `PWM_DUTY` gives 32,781 to 63,897. These fit in 16 bits but are above `TA0CCR0` (32,653), so the output is never reset (step 7 in change 7). The light was fully on. At exactly 255, Energia's "value 255 means fully on" rule also gives 100%.
- Result: the light was brightest for a gentle pull, and dimmed as you braked harder. The opposite of a brake light.

`map(JS_U_D, 500, 0, 0, 255)` maps 500 to 0 and 0 to 255. Further down is now brighter. The `if (JS_U_D < 500)` branch keeps the input in 0 to 499, so the output stays in 0 to 255 and `constrain()` is not needed. The `brake` value is what is sent in field 9.

The 500-550 dead band is kept on purpose. In that band both `duty` and `brake` are 0. That keeps P1.6 and P2.6 from ever being driven non-zero together, because they share TA0.1 (see change 7).

`pinMode(HL, OUTPUT)` in `setup()` must stay. P2.6 and P2.7 are the crystal pins by default, and setting P2.7 as a normal output is what frees P2.6 for the brake PWM. This is how the chip starts up, whatever the board. (On the G2ET the 32 kHz crystal Y1 is not connected to P2.6/P2.7 by default: SLAU772, section 2.5.)

**Before** (host harness, old `analogWrite(BL, JS_U_D)`):

| JS_U_D | Old real brightness |
|---|---|
| 1 | 0.4% |
| 50 | 19.6% |
| 128 | 50.2% |
| 200 | 78.4% |
| 254 | 99.6% |
| 255 | 100.0% |
| 256 | 100.0% |
| 300 | 100.0% |
| 400 | 100.0% |
| 499 | 100.0% |

**After** (host harness, `map(JS_U_D, 500, 0, 0, 255)`):

| JS_U_D | New `brake` | New real brightness |
|---|---|---|
| 0 | 255 | 100.0% |
| 1 | 254 | 99.6% |
| 100 | 204 | 80.0% |
| 250 | 127 | 49.8% |
| 400 | 51 | 20.0% |
| 499 | 0 | 0.0% |

**Evidence**

- Energia `wiring_analog.c`: `if (val == 0)` gives `digitalWrite(pin, LOW)`, `else if ((uint16_t)val == analog_res)` gives `digitalWrite(pin, HIGH)`, otherwise `TA0CCR1 = PWM_DUTY(val);`.
- P1.6, P2.6 and P1.2 all on TA0.1: Energia pin-to-timer mapping, checked against the TI pin functions.
- Host harness: "OLD brake" and "NEW brake" tables.

**How to test it**

1. Pull the stick down slowly. Field 9 should rise from 0 to 255, and the brake LED should get brighter the further you pull.
2. Stick centred (between 500 and 550): fields 8 and 9 are both 0, motor stopped, brake light off.
3. Push up: field 9 stays 0. Pull down: field 8 stays 0. They must never both be non-zero.

---

## Change 9: analogWrite only when the value changes

**Before** (`firmware.cpp`): `analogWrite` ran on every pass of the loop, for both outputs (see the before code in changes 7 and 8).

**After** (`ev_msp430.ino`):

```cpp
int lastDuty = -1; // CHANGE 9: last motor duty written, -1 so the first value is always written
int lastBrake = -1; // CHANGE 9: last brake light value written, -1 so the first value is always written
```

```cpp
  if (duty != lastDuty) { // CHANGE 9: only write when the duty changes, each analogWrite glitches the pin
    analogWrite(Motor, duty); // CHANGE 7+9: was analogWrite(Motor, JS_U_D), now writes the scaled duty
    lastDuty = duty; // CHANGE 9: remember what was written
  }
```

```cpp
  if (brake != lastBrake) { // CHANGE 9: only write when the brightness changes
    analogWrite(BL, brake); // CHANGE 8+9: was analogWrite(BL, JS_U_D), now writes the scaled brightness
    lastBrake = brake; // CHANGE 9: remember what was written
  }
```

**Why**

- The first thing Energia's `analogWrite` does is `pinMode(pin, OUTPUT)`. That clears the pin's function-select bit (`*sel &= ~bit;`), which disconnects the pin from the timer. A few lines later Energia connects it again.
- For those few microseconds the pin is a plain output at its latch level, which is LOW after any earlier `analogWrite(..., 0)`. So every call can cut a short low notch into the PWM. There can also be one full-high period when the duty is lowered part-way through a cycle.
- For the motor and the LED that is harmless. For the speed test it is not. The port only needs a pulse of about 20 ns to register an edge. Each notch while the output is high is a false falling edge on P2.2 when P1.6 is jumpered across.
- Once the serial prints only happen every 500 ms (change 10), the loop runs about 1000 to 2000 times a second. At 50% duty that could add hundreds of false edges per second to the real 490. This is likely but has not been measured.
- On the rig, each notch is also a tiny off-blip on the TIP121.
- The fix: remember the last value written and only call `analogWrite` when it changes. `-1` is not a valid duty, so the first pass always writes, and the outputs start in a known state.
- The fix cuts the rewrites but does not remove them all. With the stick held still, ADC noise can still flip `duty` between two neighbouring values, and each flip is a new `analogWrite`. On the rig this is harmless, because P2.2 then carries the rig's own speed signal. For the jumper test it is why the duty must be fixed in the code (change 3, step 3).

**Evidence**

- Energia `wiring_analog.c`: `void analogWrite(uint8_t pin, int val) { pinMode(pin, OUTPUT); // pin as output ...`, followed later by `pinMode_int(pin, OUTPUT | PORT_SELECTION0);`.
- Energia `wiring_digital.c`: `*sel &= ~bit;` inside `pinMode`.
- About 20 ns minimum pulse to set a port interrupt flag: MSP430 2xx family port timing specification.

**How to test it**

1. Run the jumper test from change 3, with the temporary `duty = 128;` line (then 64, then 192). The rpm field must stay at about 3,675 (with `SLOTS 8`) at each duty.
2. Optional, to see the bug: temporarily take out the two `if` lines so `analogWrite` runs every pass, and repeat. The count may go up and drift. Put the `if` lines back.
3. With a scope on P1.6 and the temporary fixed-duty line in place, the PWM should show no short notches.

---

## Change 10: transmit array, one CSV line every 500 ms

**Before** (`firmware.cpp`), printed on every pass of the loop with no timing:

```cpp
  //Serial.print("JS_Centre");  //print the value to the monitor
  //Serial.print("\t");  //print the value to the monitor
  //Serial.print("JS_U_D");  //print the value to the monitor
  // Serial.print("\t");  //print the value to the monitor
  // Serial.print("JS_L_R");//print the value to the monitor
  // Serial.print("\t");  //print the value to the monitor
  // Serial.print("lightSensor");//print the value to the monitor
  // Serial.print("\t");  //print the value to the monitor
  Serial.print("Gear Position");
  Serial.print("\t");  //print the value to the monitor
  float Temp = tempSensor * 0.322;  //convert the pwm value from the tempsensor to celsius
  Serial.println("Temp Celsius");//print the value to the monitor
  //  Serial.print(JS_Centre);  //print the value to the monitor
  //  Serial.print("\t");  //print the value to the monitor
  //  Serial.print(JS_U_D);  //print the value to the monitor
  // Serial.print("\t");  //print the value to the monitor
  //  Serial.print(JS_L_R);//print the value to the monitor
  //  Serial.print("\t");  //print the value to the monitor
  //  Serial.print(lightSensor);  //print the value to the monitor
  Serial.print(gearPos);
  Serial.print("\t");  //print the value to the monitor
  Serial.println(Temp);  //print the value to the monitor
```

**After** (`ev_msp430.ino`). Where the prints and the `float Temp` line were:

```cpp
  // CHANGE 6+10: the old print block and the float Temp = tempSensor * 0.322 line were here; temperature is now tempTenths (change 6), sent in the transmit array at the end of loop() (change 10)
```

At the end of `loop()`, inside the 500 ms block from change 3:

```cpp
  if (elapsed >= 500) { // CHANGE 10: send one line every 500 ms
    // ... pulse copy and rpm (change 3), tempTenths (change 6), currentmA (change 5), tachoMv and tachoRpm (change 11) ...
    long tx[14] = { // CHANGE 10+11: transmit array, the order must match F_... in MSP430_Dashboard.pde (was 12 values, now 14)
      JS_Centre,              // 0 joystick button, 1 = pressed
      JS_U_D,                 // 1 joystick up/down, 0-1023
      JS_L_R,                 // 2 joystick left/right (steering), 0-1023
      lightSensor,            // 3 light sensor reading, 0-1023
      lightSensor > 220,      // 4 headlight, 1 = on (same test as the headlight code above)
      tempTenths,             // 5 temperature in tenths of a degree C
      digitalRead(S2) == LOW, // 6 right indicator switch S2, 1 = pressed
      digitalRead(S4) == LOW, // 7 left indicator switch S4, 1 = pressed
      duty,                   // 8 motor duty, 0-255
      brake,                  // 9 brake light brightness, 0-255
      rpm,                    // 10 motor speed in rpm from the optical pulses
      currentmA,              // 11 motor current in mA
      tachoMv,                // 12 tachogenerator voltage in mV (CHANGE 11)
      tachoRpm                // 13 motor speed in rpm from the tachogenerator (CHANGE 11)
    }; // CHANGE 10: end of the transmit array
    for (int i = 0; i < 14; i++) { // CHANGE 10+11: send the 14 values on one line
      Serial.print(tx[i]); // CHANGE 10: send one value as text
      if (i < 13) { // CHANGE 10+11: after every value except the last
        Serial.print(","); // CHANGE 10: a comma separates the values
      }
    }
    Serial.println(); // CHANGE 10: end of line, the dashboard reads one line at a time
  }
```

**Why**

- LO 3 asks for the data to be sent as an array, LO 4 for serial between the MSP430 and the PC, and LO 5 for a dashboard on the PC. The old code only sent the gear and the temperature, with a text header line every pass.
- One line of 14 comma-separated numbers, ended by a newline, is the simplest thing a dashboard can read: read a line, split on commas, check there are 14 parts.
- **12 became 14 (change 11).** The array first had 12 values (0 to 11). Change 11 added the tacho voltage (12) and the tacho speed (13). Three lines are marked `CHANGE 10+11` for that: the `tx[14]` line, the `i < 14` loop and the `i < 13` comma test. Inside the array (which belongs to the change on its opening line), `currentmA` gained a comma because it is no longer last, and the two new fields are marked `(CHANGE 11)` in their comments. The comment on field 10 now says "from the optical pulses", so the two speeds are not confused.
- **Why `long`, not `int`.** On the MSP430 an `int` is 16 bits (largest 32,767). The rpm field is 3,675 in the home test, but the formula can give up to 983,025 (change 3). `tachoMv` can reach 14,147 and `currentmA` 6,580, and the scaling sums need `long` anyway. 14 `long` values use 56 bytes of the 512 bytes of RAM.
- **Why every 500 ms.** The speed needs a counting window anyway (change 3), so the send uses the same window. The old code printed on every pass, which was far more data than anyone could read.
- **Field order.** The order is set by the dashboard's `F_...` constants in `MSP430_Dashboard.pde` (`F_JS_CENTRE = 0` to `F_TACHO_RPM = 13`). Each value in the array is on its own line with its index in the comment, so the firmware and the dashboard can be checked field by field.
- **Time on the wire.** A line is at most about 60 characters. Count the widest normal values: 1 + 4 + 4 + 4 + 1 + 4 + 1 + 1 + 3 + 3 + 4 (rpm) + 4 (mA) + 5 (tacho mV) + 4 (tacho rpm) = 43 digits, plus 13 commas and CR/LF = 58. At 9600 baud each character takes about 1 ms (10 bits / 9600), so a line takes about 60 ms to send. The loop waits for only part of that, because the first 16 characters go straight into the TX buffer. Once every 500 ms that is fine.
- **Why 9600 baud stays.** `Serial.begin(9600)` is your original line, unchanged. 9600 is plenty: a line of at most about 60 characters takes about 60 ms of each 500 ms window. On the G2ET the backchannel baud rate is not fixed at 9600 (SLAU772 says the eZ-FET's baud rate is configurable), so faster would work, but it is not needed. Whatever the speed, the dashboard must open the port at the same baud as the firmware: 9600, not the ESP32 dashboard's 115200.
- The serial send happens after `interrupts()`, never inside the critical section (change 3).
- The `float Temp` line is gone. The temperature is now `tempTenths` (change 6).
- The commented-out debug prints were removed too, because the array now sends all of those values.

**Field order**

| Index | Name | Unit / meaning |
|---|---|---|
| 0 | `JS_Centre` | 1 = pressed |
| 1 | `JS_U_D` | 0-1023 |
| 2 | `JS_L_R` | 0-1023 |
| 3 | `lightSensor` | raw, 0-1023 |
| 4 | headlight | 1 = on (`lightSensor > 220`, the same test that switches the headlight) |
| 5 | `tempTenths` | tenths of °C (221 = 22.1 °C) |
| 6 | S2, right indicator switch | 1 = pressed |
| 7 | S4, left indicator switch | 1 = pressed |
| 8 | motor `duty` | 0-255 |
| 9 | `brake` | 0-255 |
| 10 | `rpm` | rev/min |
| 11 | `currentmA` | mA (always 0 since change 12: P1.3 is the joystick button again) |
| 12 | `tachoMv` | mV at the rig's tacho output (change 11) |
| 13 | `tachoRpm` | rev/min, from the tacho (change 11) |

There is no header line. The dashboard should drop any line that does not have exactly 14 fields.

**Evidence**

- 9600 baud: `Serial.begin(9600)` in `firmware.cpp`, kept unchanged. The eZ-FET backchannel baud rate is configurable: SLAU772.
- Bench, 4 Nov: 21 lines in 10 s, 501 to 503 ms apart, every line exactly 12 fields (before change 11).
- Bench, 5 Nov, with change 11: every line exactly 14 fields, 0 bad lines, 501 to 503 ms apart.
- Dashboard: `MSP430_Dashboard.pde` now has `NUM_FIELDS = 14`, `F_TACHO_MV = 12` and `F_TACHO_RPM = 13`. Its parser self-test accepted good 14-field lines and rejected a 12-field line.
- `int` is 16 bits on the MSP430 (msp430-gcc), so the largest `int` is 32,767.
- Compile result: RAM 144/512 B, flash 5122/16384 B (4978 before change 11).
- About 2 s of silence after reset: Energia checks for a 32 kHz crystal at start-up, which takes about 2 s when no crystal is connected. On the G2ET, Y1 is on the board but not connected to the chip by default (SLAU772, section 2.5).

**How to test it**

1. Open the serial monitor (`pio device monitor -p /dev/cu.usbmodem2103`, 9600 baud) and press reset.
2. Expect about 2 s of nothing, then one line about every 0.5 s.
3. Each line has 14 numbers separated by commas, for example (made-up values) `0,512,509,180,0,221,0,0,0,0,0,0,0,0`.
4. Move each input and check the matching field changes: stick (1, 2, 8, 9), button (0), cover the light sensor (3, 4), indicator switches (6, 7).
5. Hold an indicator switch. Lines still arrive, a little further apart, because of the `delay(250)`.

---

## Change 11: tachogenerator on P1.1 (A1)

**Before**: nothing in the code. P1.1 was the serial receive pin (RX). `Serial.begin(9600)` set it up, but your code never read anything from the PC.

**After** (`ev_msp430.ino`):

```cpp
#define TACHO_IN A1 // CHANGE 11: A1 (P1.1) was the UART receive pin, never used (the board only sends), now the rig tachogenerator (CHANGES.md #11)
#define TACHO_DIV 43 // CHANGE 11: tacho divider 33k/10k, rig volts = pin volts x 4.3, written x10 to keep whole numbers
#define TACHO_MV_PER_1000RPM 2500 // CHANGE 11: tacho output in mV per 1000 rpm - 2500 per the Feedback 33-100 manual, calibrate it in the lab
```

In `setup()`, after the speed interrupt is armed:

```cpp
  pinMode(P1_1, INPUT); // CHANGE 11: P1.1 stops being the UART receive pin so it can be the tacho input (sending on P1.2 still works)
```

In `loop()`, with the other readings:

```cpp
  int tachoRaw = analogRead(TACHO_IN); // CHANGE 11: rig tachogenerator voltage, after the 33k/10k divider
```

At the end of `loop()`, inside the 500 ms block, straight after `currentmA` (change 5):

```cpp
    long tachoMv = (long)tachoRaw * VCC_MV * TACHO_DIV / 10230; // CHANGE 11: pin mV x 4.3 = tacho mV at the rig
    long tachoRpm = tachoMv * 1000 / TACHO_MV_PER_1000RPM; // CHANGE 11: tacho mV -> rpm using the tacho constant
```

In the transmit array (the rest of it is in change 10):

```cpp
    long tx[14] = { // CHANGE 10+11: transmit array, the order must match F_... in MSP430_Dashboard.pde (was 12 values, now 14)
      // ... fields 0 to 10 (change 10) ...
      currentmA,              // 11 motor current in mA
      tachoMv,                // 12 tachogenerator voltage in mV (CHANGE 11)
      tachoRpm                // 13 motor speed in rpm from the tachogenerator (CHANGE 11)
    }; // CHANGE 10: end of the transmit array
    for (int i = 0; i < 14; i++) { // CHANGE 10+11: send the 14 values on one line
      Serial.print(tx[i]); // CHANGE 10: send one value as text
      if (i < 13) { // CHANGE 10+11: after every value except the last
```

**Why**

*Why a second speed measurement.*
- The rig has a tachogenerator on the motor shaft (Feedback 33-002 manual). It is a small generator: its output voltage rises in step with the speed. The manual gives "nominal 2.5V/1000 r/min".
- The optical count (change 3) and the tacho measure the same motor-shaft speed in two separate ways. If fields 10 and 13 agree, both are probably right. If the optical speed is out by a whole-number factor (for example 2 or 8), `SLOTS` is wrong.
- The tacho has finer steps: about 5.5 rpm per ADC count, against 15 rpm per pulse for the optical count.

*Why P1.1.*
- All 16 I/O pins were already in use.
- On this chip only the Port 1 pins (P1.0 to P1.7) have analogue inputs (A0 to A7).
- The firmware only sends to the PC, on P1.2 (TXD). It never reads from the PC. So the receive pin, P1.1 (A1), was the one analogue-capable pin doing nothing useful.
- Rejected: taking A3 back from the current sense would lose a rig measurement. Taking a pin from the steering, the throttle, the light sensor or the temperature would break graded brief outcomes.

*Why `pinMode(P1_1, INPUT)` in `setup()`.*
- `Serial.begin(9600)` hands P1.1 and P1.2 to the chip's UART (USCI_A0). It does that by setting the pins' function-select bits (`P1SEL` and `P1SEL2`).
- Energia's `pinMode` clears both select bits for the pin it is given (`*sel &= ~bit;` for each select register, in `wiring_digital.c`). That disconnects the UART receiver from P1.1, so the pin becomes a plain input that the ADC can read.
- P1.2 keeps its select bits, so sending still works. `Serial.begin()` is the first line of `setup()`, so `pinMode(P1_1, INPUT)` runs after it and is not undone.
- Side effect: the board can no longer receive anything from the PC. Nothing used that.

*Why the J101 RXD jumper must come off.*
- On the G2ET the eZ-FET's UART reaches P1.1 and P1.2 through the J101 jumper block. With the RXD jumper fitted, the eZ-FET's UART transmit output drives P1.1 high, and the tacho reading is stuck at full scale.
- Bench evidence (5 Nov): with RXD still fitted, A1 read raw about 1023, so field 12 was 14,147 mV and field 13 was 5,658 rpm. That is exactly the full-scale figure worked out below.
- Keep the TXD jumper. The board still sends on P1.2.

*The input network.*
- Tacho + → 33 kΩ → node → 10 kΩ → GND. Node → 1 kΩ → P1.1. A 1 µF (or 10 µF) capacitor from P1.1 to GND. A BAT54S clamping P1.1 to VCC and to GND. The tacho 0 V is the rig 0 V, joined to LaunchPad GND at the star point.
- The 33k/10k divider: pin volts = tacho volts × 10 / 43. So tacho volts = pin volts × 4.3.
- Why such a big divider: the manual says the tacho outputs come "from operational amp", and the unit's op-amps run on ±15 V. So the tacho cannot go much beyond about ±13 to 14 V. At 14 V the pin sees 3.26 V, just under the 3.29 V top of the ADC range, so nothing clips. Even a full 15 V gives 3.49 V, still under the pin's 3.59 V limit (VCC + 0.3 V).
- The cost: at the expected top speed of about 2,500 rpm the tacho gives about 2.5 × 2.5 = 6.25 V. That is 1.45 V at the pin, raw about 452. So less than half of the ADC range is used. Safety was chosen over resolution, and 5.5 rpm per count is still finer than the optical count.
- The 1 kΩ limits the current into the clamp diodes, as on the current input (change 5).
- The capacitor smooths the ripple from the tacho's commutator. The pin sees the divider as about 8.7 kΩ (33k and 10k in parallel is 7.67 kΩ, plus the 1 kΩ). With 1 µF the time constant is about 8.7 ms. With 10 µF it is about 87 ms. With 1 µF it settles in about 43 ms (5 time constants), well inside one 500 ms line. With 10 µF it takes about 0.43 s, almost the whole window, so after a speed change the next line may not have caught up yet. Start with 1 µF. Use 10 µF only if field 12 jitters.
- The tacho is two-way (bipolar). The manual says pin 31 of the 34-way socket is "–ve for clockwise rotation" and pin 32 is +ve for clockwise. A negative voltage reads 0: the BAT54S holds the pin a few tenths of a volt below GND, and the current is under 0.4 mA even at −14 V, well inside the 2 mA limit. So use the output that is **positive** in the direction the TIP121 drives the motor. Measure which one that is first (step 4 below).

*The formulas, step by step.*
- `tachoRaw * VCC_MV / 1023` would be the millivolts at the pin (the same idea as change 5).
- × 4.3 gives the millivolts at the tacho. Whole-number maths cannot multiply by 4.3, so `TACHO_DIV` is 43 (4.3 × 10) and the code divides by 10230 instead of 1023. raw × 3290 × 43 / 10230 is the same as raw × 3290 / 1023 × 4.3.
- `tachoRpm = tachoMv * 1000 / TACHO_MV_PER_1000RPM`. With 2500 mV per 1000 rpm, 6,250 mV gives 2,500 rpm.
- Overflow check. `(long)` turns `tachoRaw` into a 32-bit number before the first multiply, so the whole sum is done in `long`. The largest product is 1023 × 3290 × 43 = 144,723,810. A `long` holds up to 2,147,483,647, so it fits. Without `(long)` the sum would be done in 16-bit `int` (largest 32,767) and wrap. In the second line, `tachoMv` is already a `long`, and the largest product is 14,147 × 1000 = 14,147,000, which also fits.
- Resolution: one count is 3290 × 4.3 / 1023 = 13.8 mV at the tacho. At 2.5 V per 1000 rpm that is about 5.5 rpm.
- Full scale (raw 1023) is 14.1 V at the tacho. The firmware sends 14,147 mV and 5,658 rpm. Integer division drops the fraction each time.

| Raw A1 | Field 12, `tachoMv` | Field 13, `tachoRpm` (2500 mV per 1000 rpm) |
|---|---|---|
| 0 | 0 | 0 |
| 1 | 13 | 5 |
| 238 | 3,291 | 1,316 |
| 362 | 5,006 | 2,002 |
| 452 | 6,250 | 2,500 |
| 1023 | 14,147 | 5,658 |

*Calibration.*
- 2500 is the manual's "nominal" figure. The other official manual (33-033) says "approximately 0.35V per 1000 r/min", through a different workboard. So the real figure at the socket you use must be measured.
- The handheld tachometer gives the true speed. Point it at the motor shaft or the brake disc, not the output shaft, which turns 32 times slower.
- `TACHO_MV_PER_1000RPM` = field 12 × 1000 / handheld rpm. Example with made-up numbers: field 12 reads 5,000 mV while the handheld reads 2,000 rpm, so the constant is 5,000 × 1000 / 2,000 = 2,500.
- Calibrating this way also takes care of the divider resistors' tolerance in field 13. Field 12 still includes it.

*Dashboard.* `MSP430_Dashboard.pde` was updated to match: `NUM_FIELDS = 14`, the CSV header gains `tachoMv,tachoRpm`, and `F_TACHO_MV = 12`, `F_TACHO_RPM = 13`. It shows "Speed, optical (rpm)" and "Speed, tacho (rpm)" side by side, with the tacho volts underneath.

**Evidence**

- Tacho on the motor shaft, "nominal 2.5V/1000 r/min", pin 31 "–ve for clockwise rotation" and pin 32 +ve, "outputs from operational amp", ±15 V supplies, about 2,500 rpm with ±8 V into the power amplifier (about 2,000 rpm on PWM drive): Feedback 33-002 manual, appendix B.
- "approximately 0.35V per 1000 r/min": Feedback 33-033 manual.
- P1.1 is both the UART receive pin and analogue input A1; analogue inputs only on Port 1: SLAS735 pin functions.
- `pinMode` clears both function-select bits: Energia `wiring_digital.c` (`pinMode_int`, `*sel &= ~bit;`).
- J101 jumper block between the eZ-FET and P1.1/P1.2: SLAU772.
- Bench, 5 Nov: with the RXD jumper fitted, raw about 1023 gave 14,147 mV and 5,658 rpm, as predicted. Every line had 14 fields, 0 bad lines, 501 to 503 ms apart. Sending on P1.2 was not affected by taking P1.1 off the UART.
- Dashboard: builds; its parser self-test accepted two good 14-field lines and logged them under the new header, and rejected a 12-field line and 4 other bad lines.
- Compile result with change 11: flash 5122/16384 B, RAM 144/512 B.
- The table above was worked out with the firmware's integer maths.

**How to test it**

At home:

1. USB unplugged: remove the J101 RXD jumper. Keep TXD. Plug in and open the serial monitor. Lines still arrive, with 14 fields. Ignore fields 12 and 13 until the network is built: P1.1 floats, so they can show anything.
2. Build the network. Tacho input to GND: field 12 reads 0 or 13 (raw 0 or 1), field 13 reads 0 or 5. If field 12 stays at 14,147 and field 13 at 5,658, the RXD jumper is still fitted.
3. Tacho input to LaunchPad VCC (3.29 V): the pin sees 0.765 V, raw about 238, field 12 about 3,291 (3,277 to 3,305 for raw 237 to 239), field 13 about 1,316. Field 12 should match a meter reading of the input, in mV, to within about 2%.

In the lab:

4. Before connecting anything to the LaunchPad, run the motor forward with the TIP121 and measure the tacho outputs with a meter (pin 32 and pin 31 on the 34-way socket against pin 21, or the panel's "tacho" socket and its reversed one). Use the one that is positive. Check it stays under about 14 V at full speed.
5. Rig off: connect that output to the network, and the tacho 0 V (pin 21) to LaunchPad GND at the star point.
6. Calibrate: run at a steady speed, read the handheld tachometer and field 12, and work out `TACHO_MV_PER_1000RPM` as above. Repeat at 2 or 3 speeds and use the average. Put it in the `#define` and reflash.
7. At 2 or 3 speeds, compare field 10 (optical), field 13 (tacho) and the handheld. They should agree to within the steps: 15 rpm for the optical count, about 5.5 rpm for the tacho.

---

## Change 12: joystick centre button back on P1.3 (3 Dec)

**Before** (`ev_msp430.ino`, changes 4 and 5):

```cpp
#define JS_SEL P2_3 // CHANGE 1+4: P2.3 was switch S3 (gears dropped), now the joystick centre button (CHANGES.md #1, #4)
#define CURRENT_IN A3 // CHANGE 5: A3 (P1.3) was the joystick centre button, now the rig motor current (CHANGES.md #5)
  int JS_Centre = (digitalRead(JS_SEL) == LOW); // CHANGE 4: joystick button is now a switch on P2.3, 1 = pressed
  int currentRaw = analogRead(CURRENT_IN); // CHANGE 5: rig motor current, after the 10k/10k divider
    long currentmA = (long)currentRaw * VCC_MV * 2 / 1023; // CHANGE 5: pin mV x 2 (divider halves it); 1 V/A, so mV = mA
```

**After** (`ev_msp430.ino`):

```cpp
// CHANGE 12: #define JS_SEL P2_3 was here (CHANGE 4); P2.3 is switch S3 on the application board again, not read (gears dropped) (CHANGES.md #12)
#define JS_IN A3 // CHANGE 12: A3 (P1.3) is the joystick centre button again, as wired on the application board (was the rig current, CHANGE 5) (CHANGES.md #12)
  int JS_Centre = (analogRead(JS_IN) < 512); // CHANGE 12: pressed pulls P1.3 to 0V, released R6 holds it near 1023, 1 = pressed
  // CHANGE 12: int currentRaw = analogRead(CURRENT_IN) was here (CHANGE 5); P1.3 is the joystick button again, so there is no current input
    long currentmA = 0; // CHANGE 12: no current input any more, sent as 0 so the line still has 14 values (current is read on the bench supply)
```

**Why**

- Changes 4 and 5 needed two wires moved on the application board: the joystick SEL wire from P1.3 to P2.3, and S3 off P2.3. The board is wired as in the brief (S1 on P2.2, S3 on P2.3, SEL on P1.3), and those moves were never made.
- With that wiring, change 4 read S3 as the joystick button, so pressing S3 lit the joystick lamp on the dashboard and pressing the joystick did nothing. Change 5 read the real joystick button as a "current".
- The rig current input was never connected (the 34-way connector was not accessible), and on 3 Dec the motor current was read on the bench supply instead. So P1.3 can go back to being the joystick button, as in the original `firmware.cpp`, with no loss.
- The button is read with `analogRead(A3)`, the same call the original code used, and compared with 512 so `JS_Centre` is still 1 when pressed and 0 when released (what the dashboard expects). R6, the LaunchPad's 47 kΩ pull-up on P1.3, holds the pin near 1023 when the button is released; pressing it shorts the pin to 0 V. No `pinMode` or internal pull-up is needed on P1.3.
- `currentmA` stays in the transmit array as 0, so the line still has 14 values and the dashboard and CSV logs keep working unchanged.
- P2.3 (S3) keeps its pull-up from the change 2 loop but is not read. The gears are left out because an EV has no gearbox.
- P2.2 (S1) is still the speed input. With the optical sensor parked, pressing S1 makes falling edges, so the optical rpm field (10) can show counts when S1 is pressed.

**Evidence**

- Board wiring: the brief's "Switches" and "Analog Joy-Stick" sheets (S1 on P2_2, S3 on P2_3, SEL on P1_3), confirmed on the board on 3 Dec: pressing S3 lit the joystick lamp, pressing the joystick did nothing.
- Released level: on 4 Nov, with SEL on P1.3 and not pressed, A3 read 1021 to 1023 (README section 8).
- Build: RAM 144 of 512 bytes, flash 5086 of 16384 bytes, no warnings. Flashed on 3 Dec; the next lines had 14 values, field 0 = 0 with the button released and field 11 = 0.
- Button works: in the dashboard log `ev_2026-12-03_11-19-41.csv`, field 0 went to 1 on 3 of the 1,161 lines sent after the flash (the joystick button pressed); every other line was 0.

**How to test it**

1. Field 0 reads 0 with the joystick button released and 1 while it is pressed. The "Joystick button" lamp on the dashboard follows it.
2. Pressing S3 changes nothing on the dashboard.
3. Field 11 (current) always reads 0.
4. Do not press the LaunchPad's own P1.3 button (S1 on the G2ET) during the demo: it is on the same pin and reads as the joystick button.

---

## Hardware changes that go with the code

Full wiring details are in `README.md`. In short:

**Speed input (P2.2)**
- Rig speed output → 15 kΩ → P2.2 → 27 kΩ → GND. 10k/18k is equivalent.
- 5.0 V in gives 3.21 V, and 5.5 V gives 3.54 V. The rising threshold scales with VCC (0.45 to 0.75 × VCC), so at 3.29 V the worst case is 2.47 V. 3.21 V clears it by 0.74 V.
- The pin limit is VCC + 0.3 V = 3.59 V. 5.0 V in is safe. 5.5 V in is close: only 0.05 V of margin.
- No extra clamp needed. The chip's own diodes, with the 15 kΩ in series, keep the current under 2 mA up to about 35 V in (pin held at 3.29 V: (35 − 3.29) / 15 kΩ minus the 0.12 mA that flows in the 27 kΩ is about 2 mA).
- 1 nF from P2.2 to GND only if the scope shows noise in the lab.
- If the rig output turns out to be open-collector: no divider, use a 10 kΩ pull-up to LaunchPad VCC instead.
- Where the signal comes from: preferably pin 8 (or 7) of the rig's 34-way socket, with pin 21 (0 V) to LaunchPad GND (Feedback 33-002 manual). The wires of the cable cut off the sensor board are **not confirmed**: identify them with a meter first (change 3, "How to test it", step 8).

**Current input (P1.3/A3)**
- Rig current output → 10 kΩ → node A → 10 kΩ → GND.
- Node A → 1 kΩ → P1.3.
- 10 µF from P1.3 to GND.
- BAT54S (or two BAT85) clamping P1.3 to VCC and to GND.
- k = 0.5, 6.43 mA per count, 6.58 A full scale. Survives about ±30 V.
- R6 (47 kΩ pull-up on P1.3, fitted on the G2ET) must be removed, or calibrated out (change 5).
- If the lab shows the output never goes above about 3 V, 10k/22k gives better resolution (the factor 2 in the code would then change).

**Tacho input (P1.1/A1)**
- Remove the J101 RXD jumper on the LaunchPad. Keep TXD.
- Rig tacho output (the one that is positive for the drive direction, measured first) → 33 kΩ → node B → 10 kΩ → GND.
- Node B → 1 kΩ → P1.1.
- 1 µF (or 10 µF) from P1.1 to GND.
- BAT54S clamping P1.1 to VCC and to GND.
- Tacho 0 V (pin 21 on the 34-way socket) to LaunchPad GND at the star point.
- k = 10 / 43 (× 4.3 in the code), 13.8 mV (about 5.5 rpm) per count, 14.1 V full scale. A tacho of up to 14 V cannot clip, and even 15 V stays under the pin limit.

**Motor drive (TIP121, low side, 24 V)**
- Base resistor 1 kΩ → **470 Ω**. The 1 kΩ is what is fitted now (P1.6 → 1 kΩ → TIP121 base). Do not go below 390 Ω.
  - With 1 kΩ (now): base current ≈ (3.29 V − 1.3 V) / 1 kΩ ≈ 2.0 mA at light load. About 0.08 mA of that goes into the transistor's internal 8 kΩ resistor, leaving about 1.9 mA. The pin's own output drop (up to about 0.3 V) lowers the top figure to about (3.29 − 0.3 − 1.3) / 1 kΩ ≈ 1.7 mA. At 3 A, VBE rises to 2.5 V, so base current ≈ (3.29 − 2.5) / 1 kΩ ≈ 0.79 mA, about 0.71 mA after the 8 kΩ. The minimum gain of 1000 does not show saturation: the datasheet measures it at VCE = 3 V. Its saturation test uses IB = 12 mA at IC = 3 A, so allow about 250 times the base current. 1.9 mA × 250 ≈ 0.48 A, or about 0.40 A after the pin drop ((1.7 − 0.08) mA × 250). So 1 kΩ keeps the transistor saturated up to only about 0.4 to 0.5 A of collector current. That is the same rule as the 470 Ω limit below: 1 kΩ gives only about 0.46 times the base current of 470 Ω, so it gets about half the current.
  - So 1 kΩ is fine for the small kit motor at home. It drove it in the 4 Nov bench test (the kit motor's current was not measured). It is too weak for the rig motor at 2 to 3 A: the transistor would leave saturation, work as a linear amplifier and overheat. **Swap it for 470 Ω before the rig.**
  - Side note, the course handout's 10 kΩ: base current ≈ (3.29 V − 1.3 V) / 10 kΩ ≈ 0.20 mA. About 0.08 mA of that goes into the internal 8 kΩ, leaving about 0.12 mA. By the same × 250 rule that only supports about 0.03 A of collector current (0.12 mA × 250) before the transistor leaves saturation. Even the gain of 1000 would only give about 0.1 A. Above that it works as a linear amplifier and dissipates up to 24 V × I, easily beyond its 2 W free-air rating, and the motor never reaches full speed. The speed-vs-duty curve would then measure the transistor, not the motor.
  - With 470 Ω: IB = (VCC − VBE) / 470 Ω. VBE(on) is about 1.3 V at light load. The TIP120-series datasheet maximum is 2.5 V at IC = 3 A. That gives IB ≈ (3.29 − 1.3)/470 ≈ 4.2 mA at most, falling to about (3.29 − 2.5)/470 ≈ 1.7 mA at 3 A. The pin's own output drop (VOH is about VCC − 0.3 V near 6 mA) lowers the top figure to about 3.6 mA. Either way it is under the 6 mA per-pin limit.
  - Why not below 390 Ω: at 390 Ω the top figure is (3.29 − 1.3)/390 ≈ 5.1 mA, still under 6 mA. At 330 Ω it would be about 6.0 mA, at the limit.
  - Expect it to saturate up to a little under 1 A (about 3.5 to 4.15 mA after the 8 kΩ, × 250 ≈ 0.9 to 1.0 A) and be marginal at about 2 A (VCE about 1 to 1.5 V). At 3.29 V the base current is lower than on a 3.6 V board: about 13 % lower at light load and about 28 % lower at 3 A (4.2 mA instead of 4.9 mA, 1.7 mA instead of 2.3 mA), so treat these figures as the best case. If the motor needs 2 A or more, the upgrade is a logic-level MOSFET with RDS(on) specified at VGS of 3.3 V or less.
- Flyback diode across the motor, cathode to +24 V: **1N5822** (3 A, 40 V Schottky). A 1N4001 is only acceptable if the measured current is under 1 A.
- Heatsink on the TIP121.
- No base pull-down needed. The TIP121's internal 8 kΩ holds it off.
- **Star ground** at the TIP121 emitter: the 24 V negative, the rig 0 V and the LaunchPad GND all meet at one point.
- Before fitting the TIP121, confirm the rig's own servo amplifier is disconnected from the armature.

**LaunchPad and application board**
- Remove the application-board S1 wire from P2.2. S1 shorts the pin to ground and would make false speed counts.
- Remove the S3 wire from P2.3. Otherwise S3 would also read as the joystick button.
- Move the joystick SEL wire from P1.3 to P2.3.
- Remove the LaunchPad J101 RXD jumper. With it fitted, the eZ-FET drives P1.1 high and the tacho reads full scale (change 11). Keep the TXD jumper, or no lines reach the PC.
- Remove the LaunchPad J7 jumper for P1.6 (LED D2, through R8 470 Ω). The LED shares the pin and takes base current from the TIP121. It would also light during the speed test.
- Remove the LaunchPad J6 jumper for P1.0 (LED D1, through R4 390 Ω). P1.0 is the light sensor input (A0). In dim light the LDR node rises above 2 V (A0 read 711 to 733 on the bench on 4 Nov, 2.29 to 2.36 V), where the LED can conduct and load the LDR divider. In the 4 Nov test the light reading stayed at 722 to 733 the whole time; J6 is one possible cause (not confirmed). On 5 Nov the sensor responded normally (about 315 in room light, 70 to 100 under a torch, up to 592 covered; README section 8). Check whether D1 glows faintly.
- Remove all three J8 jumpers for the RGB LED D3:
  - P2.1 (red, R12 110 Ω): P2.1 is the left indicator output. The red LED would light with the indicator and draw extra current.
  - P2.3 (green, R13 16 Ω): P2.3 is the joystick button input with the weak internal pull-up. The LED loads the pull-up and can make the high level marginal.
  - P2.5 (blue, R11 24 Ω): P2.5 is switch S2 with the internal pull-up. Same problem as P2.3.
  - On the bench P2.3 and P2.5 both read high at rest, so it worked on the day, but it is marginal by design.
- Remove R6 on P1.3 (47 kΩ pull-up for the on-board P1.3 button, fitted on the G2ET; C12 next to it is not fitted). It is the 0603 resistor next to that button. If you keep it, do the two-point calibration in change 5. Never press the on-board P1.3 button once the current network is connected.

**Constants to set**
- `VCC_MV`: 3290, already set. Measured by the MSP430 against its internal 2.5 V reference (3289 to 3292), and it agrees with the board's 3.3 V regulator. A multimeter check is optional (change 6).
- `SLOTS`: 8, from the Feedback 33-002 manual. Count the marks in the lab to confirm (change 3).
- `TACHO_MV_PER_1000RPM`: 2500, the manual's nominal figure. Calibrate it in the lab against the handheld tachometer (change 11).
- `TACHO_DIV`: 43, only changes if the 33k/10k divider changes (it is (33 + 10) / 10 × 10).

---

## Things deliberately not changed, and why

The aim was the smallest set of changes that meets the brief and the rig work, so you can explain every line.

- **`delay(250)` in the indicator code.** It is not really a debounce. It pauses the whole loop for 250 ms while a switch is held. It stays because it works, and it does not break anything new: pulses are counted by interrupt, `millis()` keeps running during `delay()`, and the rpm divides by the real elapsed time.
- **Indicators are solid, not flashing.** This is your original behaviour. If the lecturer expects flashing, it can be added later with a `millis()` timer.
- **Comment style.** Your one-comment-per-line style is kept, and new lines follow it. The only change is the spacing from the 5 Nov formatting pass, which you asked for (see "Formatting pass (5 Nov)").
- **Direction is not measured.** The disc's two tracks are 90° apart, so comparing them would show which way the motor turns. Only one track is used, because speed is all the brief needs. The tacho's sign would also show direction, but the BAT54S clamps negative voltages to a reading of 0 (change 11).
- **Nothing is received from the PC.** P1.1 is now the tacho input (change 11), so the board cannot take commands from the dashboard. Nothing ever used that. Adding commands later would need P1.1 back as the receive pin, and there is no other free analogue pin for the tacho, so one rig measurement would have to go.
- **`analogReference(DEFAULT)`.** Only the comment changed. Reasons in change 6.
- **No start/stop logic on the joystick button.** It is read and sent to the dashboard, nothing more. No requirement asks for more.
- **No software averaging.** The 10 µF capacitor does the averaging on the current input, and the 1 µF or 10 µF does it on the tacho input (change 11). Several `analogRead` calls back to back would not help anyway: 8 to 16 reads take only about 0.6 to 1.2 ms, less than one 2.04 ms PWM cycle. Add averaging only if lab readings jitter.
- **No Timer capture for speed.** P2.2 is Timer1 input TA1.1, so the hardware could time each pulse. Counting pulses is simpler to explain and good enough. Only change it if the lab data shows it is needed.
- **No `constrain()` around the `map()` calls.** The `if` branches already keep the inputs in range (changes 7 and 8).
- **9600 baud.** It is your original `Serial.begin(9600)`, and it is fast enough for one line every 500 ms (change 10).

---

## Pin map before and after

| Pin | Energia name | Before (`firmware.cpp`) | After (`ev_msp430.ino`) | Changed |
|---|---|---|---|---|
| P1.0 | A0 | Light sensor (LDR), `analogRead` | Same. J6 jumper (LED D1) removed. | Wiring only |
| P1.1 | A1 | Serial RX (USB backchannel), never read by the code | Rig tachogenerator through 33k/10k + 1k + 1 µF (or 10 µF) + BAT54S, `pinMode(P1_1, INPUT)`, `analogRead(A1)`. J101 RXD jumper removed. | Yes (11) |
| P1.2 | | Serial TX (USB backchannel). Shares TA0.1, never `analogWrite` it. | Same. J101 TXD jumper stays. | No |
| P1.3 | A3 | Joystick centre button, `analogRead(A3)` | Joystick centre button, `analogRead(A3) < 512` (change 12). Changes 4 and 5 had made it the rig current input; that input was never connected. | Back to the original (12) |
| P1.4 | A4 | Joystick up/down, `analogRead` | Same | No |
| P1.5 | A5 | Joystick left/right, `analogRead` | Same | No |
| P1.6 | | Motor PWM (TA0.1) to TIP121 base | Same, now through 470 Ω (was 1 kΩ). J7 jumper (LED D2) removed. | Wiring only |
| P1.7 | A7 | LM35 temperature, `analogRead` | Same | No |
| P2.0 | | Right indicator light (RIL), output | Same | No |
| P2.1 | | Left indicator light (LIL), output | Same. J8 red jumper (RGB LED D3) removed. | Wiring only |
| P2.2 | 10 | S1 gear up, `INPUT_PULLUP` | Rig speed pulses (one track of the brake disc, 8 per turn) through 15k/27k, `INPUT`, falling-edge interrupt | Yes (1, 2, 3) |
| P2.3 | 11 | S3 gear down, `INPUT_PULLUP` | S3, `INPUT_PULLUP`, not read (gears left out; change 12). | Yes (1, 12) |
| P2.4 | 12 | S4 left indicator switch, `INPUT_PULLUP` | Same | No |
| P2.5 | 13 | S2 right indicator switch, `INPUT_PULLUP` | Same. J8 blue jumper (RGB LED D3) removed. | Wiring only |
| P2.6 | | Brake light PWM (TA0.1) | Same | No |
| P2.7 | | Headlight, output. Setting it as an output also frees P2.6 from the crystal function. | Same | No |
