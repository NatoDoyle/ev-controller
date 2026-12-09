# IES EV controller

This is my EV controller interface project for the Interactive Embedded Systems (IES) module at TU Dublin. Since 1 Nov 2026 the graded build has run on an MSP-EXP430G2ET LaunchPad.

## Where things are

| Folder | Contents |
|---|---|
| [`Submission/`](Submission/) | The report, logbook and presentation |
| [`Submission/Code/ev_msp430/`](Submission/Code/ev_msp430/) | The MSP430 firmware. [`README.md`](Submission/Code/ev_msp430/README.md) explains how to build and flash it, and [`CHANGES.md`](Submission/Code/ev_msp430/CHANGES.md) explains each change made to the original code. |
| [`Submission/Code/MSP430_Dashboard/`](Submission/Code/MSP430_Dashboard/) | Processing dashboard that reads the serial line and logs it to CSV, with the 3 Dec 2026 logs |
| [`docs/`](docs/) | Report figures, the A3 poster, and the design spec and build plan |
| [`archive/`](archive/) | Superseded work: the original `firmware.cpp`, the two ESP32 ports and the old ESP32 dashboard |

The lecture notes are the college's copyright, so they stay on my machine and are not in this repo.

## Build

```
cd Submission/Code/ev_msp430
pio run -t upload
```
