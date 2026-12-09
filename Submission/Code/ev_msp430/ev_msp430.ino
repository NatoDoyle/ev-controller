#define RIL P2_0 // define P2.0 as right indicator light
#define LIL P2_1 // define P2.1 as left indicator light
#define SPEED_IN P2_2 // CHANGE 1+3: P2.2 was switch S1 (gears dropped), now the rig speed pulses (CHANGES.md #1, #3)
// CHANGE 12: #define JS_SEL P2_3 was here (CHANGE 4); P2.3 is switch S3 on the application board again, not read (gears dropped) (CHANGES.md #12)
#define S4 P2_4 // define P2.4 as switch 4
#define S2 P2_5 // define P2.5 as switch 2
#define Motor P1_6 // define P1.6 as the motor
#define BL P2_6 // define P2.6 as the brakelight
#define HL P2_7 // define P2.7 as headlight

// CHANGE 1: int gearPos and int displayValue[4] were here, both removed (gears dropped; displayValue was never used) (CHANGES.md #1)
#define JS_IN A3 // CHANGE 12: A3 (P1.3) is the joystick centre button again, as wired on the application board (was the rig current, CHANGE 5) (CHANGES.md #12)
#define SLOTS 8 // CHANGE 3: marks per revolution on one track of the rig's disc - 8 per the Feedback 33-100 manual, count them in the lab to confirm (CHANGES.md #3)
#define VCC_MV 3290 // CHANGE 6: LaunchPad VCC in millivolts (ADC full scale) - 3290 measured on this MSP-EXP430G2ET on 4 Nov with the chip's internal 2.5V reference (CHANGES.md #6)
#define TACHO_IN A1 // CHANGE 11: A1 (P1.1) was the UART receive pin, never used (the board only sends), now the rig tachogenerator (CHANGES.md #11)
#define TACHO_DIV 43 // CHANGE 11: tacho divider 33k/10k, rig volts = pin volts x 4.3, written x10 to keep whole numbers
#define TACHO_MV_PER_1000RPM 2500 // CHANGE 11: tacho output in mV per 1000 rpm - 2500 per the Feedback 33-100 manual, calibrate it in the lab

volatile unsigned int pulseCount = 0; // CHANGE 3: pulses counted by countPulse(), volatile because the interrupt changes it
unsigned long lastSend = 0; // CHANGE 3: time in ms when the last line was sent (start of the 500 ms window)
int lastDuty = -1; // CHANGE 9: last motor duty written, -1 so the first value is always written
int lastBrake = -1; // CHANGE 9: last brake light value written, -1 so the first value is always written

void countPulse() { // CHANGE 3: interrupt routine, runs on every falling edge on P2.2
  pulseCount++; // CHANGE 3: add one pulse - nothing else, so it is over quickly
}

void setup() {
  Serial.begin(9600); // set baud rate
  analogReference(DEFAULT); // CHANGE 6: sets Vref to VCC, which is 3.29V on this LaunchPad (VCC_MV)

  pinMode(RIL, OUTPUT); // set pins to output
  pinMode(LIL, OUTPUT); // set pins to output
  pinMode(HL, OUTPUT); // set pins to output
  pinMode(BL, OUTPUT); // set pins to output
  pinMode(Motor, OUTPUT); // set P1.6 to output

  for (int pin = 11; pin <= 13; pin++) { // CHANGE 2: start at 11 (P2.3), P2.2 must not get a pull-up
    pinMode(pin, INPUT_PULLUP);
  }

  pinMode(SPEED_IN, INPUT); // CHANGE 2: plain input with no pull-up, the resistor divider sets the level
  attachInterrupt(SPEED_IN, countPulse, FALLING); // CHANGE 3: call countPulse() on every high-to-low edge
  pinMode(P1_1, INPUT); // CHANGE 11: P1.1 stops being the UART receive pin so it can be the tacho input (sending on P1.2 still works)
  lastSend = millis(); // CHANGE 3: first 500 ms window starts at the end of setup
}

void loop() {
  int JS_Centre = (analogRead(JS_IN) < 512); // CHANGE 12: pressed pulls P1.3 to 0V, released R6 holds it near 1023, 1 = pressed
  int JS_U_D = analogRead(A4); // assign the up and down inputs from the joystick
  int JS_L_R = analogRead(A5); // assign the left and right inputs from the joystick
  int lightSensor = analogRead(A0); // assign the lightsensor value
  int tempSensor = analogRead(A7); // assign the temperature value
  // CHANGE 12: int currentRaw = analogRead(CURRENT_IN) was here (CHANGE 5); P1.3 is the joystick button again, so there is no current input
  int tachoRaw = analogRead(TACHO_IN); // CHANGE 11: rig tachogenerator voltage, after the 33k/10k divider
  // CHANGE 6+10: the old print block and the float Temp = tempSensor * 0.322 line were here; temperature is now tempTenths (change 6), sent in the transmit array at the end of loop() (change 10)

  int duty; // CHANGE 7: motor duty, 0 (off) to 255 (fully on)
  if (JS_U_D > 550) { // control the motor using the inputs from the joystick
    duty = map(JS_U_D, 550, 1023, 0, 255); // CHANGE 7: scale 550-1023 to the 0-255 that analogWrite expects
  } else {
    duty = 0; // CHANGE 7: stick not pushed up, motor off
  }
  if (duty != lastDuty) { // CHANGE 9: only write when the duty changes, each analogWrite glitches the pin
    analogWrite(Motor, duty); // CHANGE 7+9: was analogWrite(Motor, JS_U_D), now writes the scaled duty
    lastDuty = duty; // CHANGE 9: remember what was written
  }

  int brake; // CHANGE 8: brake light brightness, 0 (off) to 255 (full)
  if (JS_U_D < 500) {
    brake = map(JS_U_D, 500, 0, 0, 255); // CHANGE 8: further down = brighter (500 -> 0, 0 -> 255)
  } else {
    brake = 0; // CHANGE 8: stick not pulled down, brake light off
  }
  if (brake != lastBrake) { // CHANGE 9: only write when the brightness changes
    analogWrite(BL, brake); // CHANGE 8+9: was analogWrite(BL, JS_U_D), now writes the scaled brightness
    lastBrake = brake; // CHANGE 9: remember what was written
  }

  if (lightSensor > 220) { // controlling the headlight using the lightsensor
    digitalWrite(HL, HIGH);
  } else {
    digitalWrite(HL, LOW);
  }

  if (digitalRead(S2) == LOW) { // controlling the right indicator using switch S2
    delay(250); // debounce
    digitalWrite(RIL, HIGH);
  } else {
    digitalWrite(RIL, LOW);
  }

  if (digitalRead(S4) == LOW) { // controlling the left indicator using switch S4
    delay(250);
    digitalWrite(LIL, HIGH);
  } else {
    digitalWrite(LIL, LOW);
  }

  // CHANGE 1: the S1/S3 gear up/down code that was here is removed (gears dropped)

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
    long tempTenths = (long)tempSensor * VCC_MV / 1023; // CHANGE 6: pin mV; LM35 is 10 mV per degree, so mV = tenths of a degree
    long currentmA = 0; // CHANGE 12: no current input any more, sent as 0 so the line still has 14 values (current is read on the bench supply)
    long tachoMv = (long)tachoRaw * VCC_MV * TACHO_DIV / 10230; // CHANGE 11: pin mV x 4.3 = tacho mV at the rig
    long tachoRpm = tachoMv * 1000 / TACHO_MV_PER_1000RPM; // CHANGE 11: tacho mV -> rpm using the tacho constant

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
}
