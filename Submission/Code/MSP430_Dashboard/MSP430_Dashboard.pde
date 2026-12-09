/*
  Written         01/11/2026
  by              Nathan Doyle
  Student No.     X0000000

  Revision:       1.1 (03/12/2026): the right-hand speed now shows a speed estimated
                  from the motor duty (estRpm), using the handheld tachometer readings
                  taken on the rig at 15 V with the magnetic brake off. The optical and
                  tacho sensors are not connected; their fields are still logged to CSV.
                  1.0 (01/11/2026): first version.

  Hardware:
  MSP-EXP430G2ET LaunchPad (MSP430G2553) running ev_msp430.ino, USB cable to the PC.

  Description:
  PC dashboard for the EV Controller Interface project.
  The LaunchPad sends its transmit array every 500 ms as one line of
  14 whole numbers separated by commas, ending in a newline:
    JS_Centre,JS_U_D,JS_L_R,light,headlight,tempTenths,S2,S4,duty,brake,rpm,currentmA,tachoMv,tachoRpm
  There is no header line. After a reset the board is silent for about
  2 s (Energia checks for a crystal), and the first line can be half a line.
  Any line that is not exactly 14 whole numbers is counted as bad and ignored.
  Every good line is also saved to logs/ev_YYYY-MM-DD_HH-MM-SS.csv in this
  sketch folder, so the lab readings are kept.

  Configuration:
  9600 baud, 8 data bits, no parity, 1 stop bit (must match Serial.begin(9600) in the firmware).
  Close the Energia Serial Monitor first - only one program can use the port.
  Keys:  P = next port (or retry)   L = logging on/off (new file each time on)
  The G2ET shows two usbmodem ports: debug (e.g. usbmodem2101) and the backchannel UART (e.g. usbmodem2103). If the status bar says NO DATA, press P to move to the next port.
  Libraries: core Processing 4 and processing.serial only.
*/

import processing.serial.*;                    // Processing serial library for the USB port

final int BAUD = 9600;                         // must match Serial.begin() in the firmware
final int NUM_FIELDS = 14;                     // values on each line from the firmware (14 since CHANGE 11)
final int NO_DATA_MS = 2000;                   // no good line for this long shows NO DATA
final String HEADER = "pc_ms,JS_Centre,JS_U_D,JS_L_R,light,headlight,tempTenths,S2,S4,duty,brake,rpm,currentmA,tachoMv,tachoRpm";  // first row of the CSV
final String[] PATTERNS = {"usbmodem", "COM", "ttyACM"};  // LaunchPad port names: macOS, Windows, Linux

final int F_JS_CENTRE = 0;                     // joystick button, 1 = pressed
final int F_JS_UD     = 1;                     // joystick up/down, 0-1023
final int F_JS_LR     = 2;                     // joystick left/right, 0-1023
final int F_LIGHT     = 3;                     // light sensor raw, 0-1023
final int F_HEADLIGHT = 4;                     // headlight, 1 = on (light > 220)
final int F_TEMP      = 5;                     // temperature in tenths of a degree C
final int F_S2        = 6;                     // S2 right indicator switch, 1 = pressed
final int F_S4        = 7;                     // S4 left indicator switch, 1 = pressed
final int F_DUTY      = 8;                     // motor duty, 0-255
final int F_BRAKE     = 9;                     // brake light, 0-255
final int F_RPM       = 10;                    // rig speed in rpm from the optical pulses
final int F_CURRENT   = 11;                    // rig motor current in mA
final int F_TACHO_MV  = 12;                    // tachogenerator voltage in mV
final int F_TACHO_RPM = 13;                    // rig speed in rpm from the tachogenerator

final color C_BG = #15181D;                    // window background
final color C_TEXT = #F0F0F0;                  // main text
final color C_DIM = #9AA0A8;                   // labels
final color C_OFF = #33383F;                   // empty bars and unlit lamps
final color C_GREEN = #3CC864;                 // motor, pressed button
final color C_RED = #E04040;                   // brake, errors
final color C_AMBER = #FFB000;                 // indicators
final color C_BLUE = #50A0FF;                  // headlights, joystick, light
final float BAR_W = 430;                       // width of every bar in pixels

volatile long[] v = new long[NUM_FIELDS];      // latest good values, volatile because the serial thread swaps it
int lastGood = -NO_DATA_MS - 1;                // millis() of the last good line, starts old so NO DATA shows
int goodLines = 0;                             // good lines received
int badLines = 0;                              // lines ignored (boot noise, half lines)
Serial port = null;                            // the open serial port, null if none
String portName = "";                          // name of the open port, for the status bar
int portIndex = -1;                            // which found port is open, -1 so nextPort() starts at 0
boolean logOn = true;                          // true = save good lines to a CSV file
PrintWriter logFile = null;                    // the open CSV file, null if none
String logName = "";                           // name of the CSV file, for the status bar

void setup() {                                 // runs once at start-up
  size(900, 560);                              // window size in pixels
  surface.setTitle("MSP430 EV Dashboard");     // text on the window title bar
  textFont(createFont("SansSerif", 48));       // one smooth font, sized later with textSize()
  frameRate(20);                               // redraw 20 times a second, plenty for 2 lines a second
  println("Serial ports:");                    // console heading
  printArray(Serial.list());                   // show every port so you can see the LaunchPad name
  nextPort();                                  // open the first LaunchPad port, if there is one
}                                              // end of setup()

void draw() {                                  // runs every frame
  long[] d = v;                                // take one copy so the whole frame uses the same line
  background(C_BG);                            // clear the window
  textAlign(LEFT);                             // titles start at x
  fill(C_TEXT);                                // title colour
  textSize(28);                                // title size
  text("MSP430 EV Dashboard", 20, 42);         // window heading
  fill(C_DIM);                                 // key help colour
  textSize(15);                                // small text
  textAlign(RIGHT);                            // line up on the right edge
  text("P = next port   L = log on/off", width - 20, 40);  // key help

  drawBar("Joystick up/down", d[F_JS_UD] + " / 1023", 20, 95, d[F_JS_UD] / 1023.0, C_BLUE);  // raw stick position
  drawBar("Motor duty", d[F_DUTY] * 100 / 255 + " %", 20, 165, d[F_DUTY] / 255.0, C_GREEN);  // stick up = motor
  drawBar("Brake light", d[F_BRAKE] * 100 / 255 + " %", 20, 235, d[F_BRAKE] / 255.0, C_RED);  // stick down = brake
  drawBar("Steering (joystick left/right)", d[F_JS_LR] + " / 1023", 20, 305, d[F_JS_LR] / 1023.0, C_BLUE);  // raw steering
  drawBar("Light level (headlights on above 220)", d[F_LIGHT] + " / 1023", 20, 375, d[F_LIGHT] / 1023.0, C_AMBER);  // LDR reading
  stroke(C_TEXT);                              // centre mark colour
  line(20 + BAR_W / 2, 98, 20 + BAR_W / 2, 136);   // centre mark on the up/down bar
  line(20 + BAR_W / 2, 308, 20 + BAR_W / 2, 346);  // centre mark on the steering bar
  noStroke();                                  // no outlines on the shapes below

  textAlign(LEFT);                             // numbers start at x
  fill(C_DIM);                                 // label colour
  textSize(18);                                // label size
  text("Speed, optical (rpm)", 500, 95);       // label for the optical speed
  text("Speed, estimated (rpm)", 700, 95);     // label for the speed worked out from the duty (estRpm below)
  text("Motor duty", 500, 215);                // label
  text("Current", 630, 215);                   // label
  text("Temperature", 760, 215);               // label
  fill(C_TEXT);                                // value colour
  textSize(64);                                // big, readable from a projector (two numbers side by side)
  text(str(d[F_RPM]), 500, 165);               // optical speed (str() so it shows 1234, not 1234.000)
  text(str(estRpm((int) d[F_DUTY])), 700, 165);  // speed estimated from the motor duty
  textSize(14);                                // small text
  fill(C_DIM);                                 // dim, so it reads as a note
  text("from duty: 15 V, brake off", 700, 188);  // when the estimate is valid (tacho values are still in the CSV log)
  fill(C_TEXT);                                // back to the value colour
  textSize(34);                                // value size
  text(d[F_DUTY] * 100 / 255 + " %", 500, 255);          // duty as a percentage
  text(nf(d[F_CURRENT] / 1000.0, 0, 2) + " A", 630, 255);  // mA to A, 2 decimals
  text(nf(d[F_TEMP] / 10.0, 0, 1) + " C", 760, 255);       // tenths to degrees, 1 decimal

  drawArrow(560, 330, -1, d[F_S4] == 1);       // left indicator, lit when S4 is pressed
  drawArrow(820, 330, 1, d[F_S2] == 1);        // right indicator, lit when S2 is pressed
  fill(d[F_HEADLIGHT] == 1 ? C_BLUE : C_OFF);  // headlight lamp colour
  ellipse(530, 410, 36, 36);                   // headlight lamp
  fill(d[F_JS_CENTRE] == 1 ? C_GREEN : C_OFF); // joystick button lamp colour
  ellipse(720, 410, 36, 36);                   // joystick button lamp
  fill(C_TEXT);                                // lamp label colour
  textSize(18);                                // lamp label size
  text("Headlights " + (d[F_HEADLIGHT] == 1 ? "ON" : "OFF"), 556, 417);  // headlight state in words
  text("Joystick button", 746, 417);           // what the second lamp means

  if (port == null) {                          // no port open?
    fill(C_RED);                               // warning colour
    textSize(22);                              // warning size
    textAlign(CENTER);                         // centre it in the window
    text("No LaunchPad found - press P to retry", width / 2, 480);  // tell the user what to do
  }                                            // end of port check

  fill(C_OFF);                                 // status bar colour
  rect(0, height - 40, width, 40);             // status bar along the bottom
  fill(C_TEXT);                                // status text colour
  textSize(15);                                // status text size
  textAlign(LEFT);                             // status text starts at the left
  String logText = logFile != null ? "logs/" + logName : (logOn ? "waits for data" : "OFF");  // what the log is doing
  text("Port: " + (port != null ? portName : "none") + "   Lines: " + goodLines + "   Bad: " + badLines + "   Log: " + logText, 12, height - 15);  // status line
  if (millis() - lastGood > NO_DATA_MS) {      // no good line for 2 s?
    fill(C_RED);                               // warning colour
    textAlign(RIGHT);                          // put it at the right edge
    text("NO DATA", width - 12, height - 15);  // stale data warning
  }                                            // end of no-data check
}                                              // end of draw()

// Speed estimate from the motor duty, using the handheld tachometer readings of 3 Dec 2026
// (Feedback 33-100 rig, bench supply 15 V, magnetic brake off). Only valid with that setup.
final int[] CAL_DUTY = {0, 64, 126, 197, 245};   // duty at each reading (middle of each hold in the dashboard log)
final int[] CAL_RPM  = {0, 125, 760, 1200, 1600}; // measured motor rpm at that duty (0 = motor off)

int estRpm(int duty) {                         // straight line between the two nearest readings
  int n = CAL_DUTY.length;                     // number of readings in the table
  if (duty <= 0) return 0;                     // motor off
  int i = 1;                                   // find the first reading at or above this duty
  while (i < n - 1 && duty > CAL_DUTY[i]) i++; // past the last reading: use the last two points
  float f = (duty - CAL_DUTY[i - 1]) / (float) (CAL_DUTY[i] - CAL_DUTY[i - 1]);  // how far between the two readings, 0 to 1
  return round(CAL_RPM[i - 1] + f * (CAL_RPM[i] - CAL_RPM[i - 1]));              // rpm on the straight line between them
}                                              // end of estRpm()

void drawBar(String label, String value, float x, float y, double frac, color c) {  // one labelled bar
  textSize(18);                                // label size
  textAlign(LEFT);                             // label starts at x
  fill(C_DIM);                                 // label colour
  text(label, x, y);                           // label above the bar
  textAlign(RIGHT);                            // value ends at the bar's right edge
  fill(C_TEXT);                                // value colour
  text(value, x + BAR_W, y);                   // value above the bar, on the right
  noStroke();                                  // no outline
  fill(C_OFF);                                 // empty track colour
  rect(x, y + 8, BAR_W, 30, 4);                // the empty track
  fill(c);                                     // filled part colour
  rect(x, y + 8, BAR_W * constrain((float) frac, 0, 1), 30, 4);  // filled part, kept inside the track
}                                              // end of drawBar()

void drawArrow(float x, float y, int dir, boolean on) {  // indicator arrow, dir -1 = left, 1 = right
  fill(on ? C_AMBER : C_OFF);                  // amber when on, grey when off
  triangle(x + dir * 40, y, x, y - 30, x, y + 30);  // arrow head: tip, top corner, bottom corner
  rect(min(x, x - dir * 40), y - 12, 40, 24);  // arrow shaft behind the head
}                                              // end of drawArrow()

void serialEvent(Serial p) {                   // called on the serial thread for each full line
  try {                                        // never let one bad line stop the serial events
    String line = p.readStringUntil('\n');     // read up to and including the newline
    if (line == null) return;                  // nothing complete yet
    line = trim(line);                         // remove \r, \n and spaces at the ends
    long[] parsed = new long[NUM_FIELDS];      // new array, so a bad line never half-fills v
    if (!parseLine(line, parsed)) {            // not 14 whole numbers?
      badLines++;                              // count it (boot noise or a half line)
      return;                                  // and ignore it
    }                                          // end of check
    v = parsed;                                // swap in the whole line in one step
    lastGood = millis();                       // remember when good data arrived
    goodLines++;                               // count it
    writeLog(line);                            // save it to the CSV file
  } catch (Exception e) {                      // anything else went wrong
    badLines++;                                // count it and carry on
  }                                            // end of try
}                                              // end of serialEvent()

boolean parseLine(String line, long[] out) {   // true if line is exactly 14 whole numbers, which go in out
  String[] f = split(line, ',');               // split at every comma
  if (f.length != NUM_FIELDS) return false;    // wrong number of values
  for (int i = 0; i < NUM_FIELDS; i++) {       // each value in turn
    try {                                      // parseLong throws if it is not a whole number
      out[i] = Long.parseLong(trim(f[i]));     // text to number
    } catch (NumberFormatException e) {        // not a whole number
      return false;                            // reject the whole line
    }                                          // end of try
  }                                            // end of loop
  return true;                                 // all 14 values are good
}                                              // end of parseLine()

String[] findPorts() {                         // LaunchPad-looking ports, best match first
  StringList found = new StringList();         // list that grows as ports are found
  for (String pat : PATTERNS) {                // usbmodem first, then COM, then ttyACM
    for (String name : Serial.list()) {        // every port on this PC
      if (name.contains(pat) && !name.startsWith("/dev/tty.")) found.append(name);  // macOS: use cu. not tty.
    }                                          // end of port loop
  }                                            // end of pattern loop
  return found.array();                        // plain array of names
}                                              // end of findPorts()

void nextPort() {                              // P key and start-up: open the next LaunchPad port
  String[] ports = findPorts();                // look again, the board may have just been plugged in
  if (ports.length == 0) {                     // nothing found?
    openPort(null);                            // close any old port
    return;                                    // draw() shows the retry message
  }                                            // end of empty check
  portIndex = (portIndex + 1) % ports.length;  // next one, back to the first after the last
  openPort(ports[portIndex]);                  // open it
}                                              // end of nextPort()

void openPort(String name) {                   // closes the old port, then opens name (null = just close)
  if (port != null) port.stop();               // release the old port
  port = null;                                 // no port open now
  if (name == null) return;                    // nothing to open
  try {                                        // opening fails if the port is busy or unplugged
    port = new Serial(this, name, BAUD);       // open at 9600 baud
    port.bufferUntil('\n');                    // call serialEvent() once per full line
    portName = name;                           // show it in the status bar
    println("Opened " + name);                 // console message
  } catch (Exception e) {                      // could not open it
    port = null;                               // so draw() shows the retry message
    println("Could not open " + name + " - is the Energia Serial Monitor open?");  // most likely cause
  }                                            // end of try
}                                              // end of openPort()

synchronized void startLog() {                 // opens a new CSV file named after the date and time
  logName = "ev_" + year() + "-" + nf(month(), 2) + "-" + nf(day(), 2) + "_" + nf(hour(), 2) + "-" + nf(minute(), 2) + "-" + nf(second(), 2) + ".csv";  // e.g. ev_2026-11-05_10-30-00.csv
  logFile = createWriter("logs/" + logName);   // makes the logs folder in the sketch folder if needed
  logFile.println(HEADER);                     // column names on the first row
  logFile.flush();                             // write it to disk now
  println("Logging to logs/" + logName);       // console message
}                                              // end of startLog()

synchronized void writeLog(String line) {      // adds one good line to the CSV file
  if (!logOn) return;                          // logging switched off with L
  if (logFile == null) startLog();             // first good line: open the file
  logFile.println(millis() + "," + line);      // PC time in ms, then the line exactly as received
  logFile.flush();                             // write to disk every line, so a crash loses nothing
}                                              // end of writeLog()

synchronized void stopLog() {                  // flushes and closes the CSV file
  if (logFile == null) return;                 // no file open
  logFile.flush();                             // write anything left
  logFile.close();                             // close the file
  logFile = null;                              // so the next good line opens a new file
  println("Closed logs/" + logName);           // console message
}                                              // end of stopLog()

void keyPressed() {                            // runs when a key is pressed
  if (key == 'p' || key == 'P') nextPort();    // P: next port, or retry if none
  if (key == 'l' || key == 'L') {              // L: logging on/off
    logOn = !logOn;                            // swap on and off
    if (!logOn) stopLog();                     // off: close the file now
    println("Logging " + (logOn ? "on" : "off"));  // console message
  }                                            // end of L key
}                                              // end of keyPressed()

public void exit() {                           // runs when the window is closed or Esc is pressed
  logOn = false;                               // so a line arriving now can't open a new log file
  stopLog();                                   // flush and close the CSV so nothing is lost
  if (port != null) port.stop();               // release the port for Energia
  super.exit();                                // let Processing finish closing
}                                              // end of exit()
