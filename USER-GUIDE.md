# RC2040 User Guide

RC2040 is a Z80 / CP/M emulation of an RC2014 running on a Raspberry Pi Pico (RP2040) or Pico 2 (RP2350). It emulates the Z80, 64 KB of memory with a switchable ROM, a serial port (SIO or ACIA), an IDE/CF disk backed by files on an SD card, and a few extras: an 8-bit I/O port, a beeper, an SP0256-AL2 speech chip and NeoPixel support.

This guide is written from the current source code. See [BUILDING.md](BUILDING.md) for how to build and flash the firmware, and the project [README](../README.md) for background.

## Contents

1. [Quick start](#1-quick-start)
2. [SD card layout](#2-sd-card-layout)
3. [Configuration file (rc2040.ini)](#3-configuration-file-rc2040ini)
4. [Console and serial ports](#4-console-and-serial-ports)
5. [Switches, buttons and LEDs](#5-switches-buttons-and-leds)
6. [Memory map and ROM selection](#6-memory-map-and-rom-selection)
7. [Disks](#7-disks)
8. [I/O port map](#8-io-port-map)
9. [Sound](#9-sound)
10. [NeoPixels and the 8-bit port](#10-neopixels-and-the-8-bit-port)
11. [Fast File Serial transfer (FFS)](#11-fast-file-serial-transfer-ffs)
12. [GPIO pin map](#12-gpio-pin-map)
13. [Debugging](#13-debugging)
14. [Troubleshooting](#14-troubleshooting)
15. [Known quirks](#15-known-quirks)

## 1. Quick start

1. **Build or obtain the firmware.** Build `RC2040.uf2` as described in [BUILDING.md](BUILDING.md) and flash it by holding BOOTSEL while plugging in the Pico.
2. **Prepare the SD card.** Format it as FAT32. Copy the `rc2040` folder from the `SD Card Contents` folder to the **root** of the card, so that the files end up in `/rc2040`. Unzip any `.zip` disk images first.
3. **Wire the SD card** to the Pico (see [GPIO pin map](#12-gpio-pin-map)). Buttons and switches are optional.
4. **Connect a terminal** at **115200 baud, 8 data bits, no parity, 1 stop bit** (see [Console and serial ports](#4-console-and-serial-ports)). The sample `rc2040.ini` uses the USB serial port.
5. **Power up.** The startup messages are printed first, then the CP/M ROM starts.

You should see `SD INIT OK`, the ini description, the ROM and disk file names it is loading, a banner, and then `Pico RC2040 STARTING`.

## 2. SD card layout

All files are read from, and written to, one directory on the card: **`/rc2040`**. Every file name and sub directory used by the emulator is relative to it. The directory name is the `SD_BASE_DIR` define in `RC2040.c`.

```
/rc2040
  rc2040.ini                       configuration (see section 3)
  24886009.BIN                     ROM image (sample, SIO)
  R0001009.BIN                     ROM image (sample, ACIA)
  CPMIDE.id                        1 KB drive identity file for img disks
  diskdefs                         disk definitions (used by FFS and cpmtools)
  CPM Inc Transient Apps SIO2.img  CP/M disk image (unzipped from the sample zip)
```

| File | Purpose |
|---|---|
| `rc2040.ini` | Tells the firmware which ROM, disk and options to use. Required in practice. |
| ROM image | The ROM file named by `romfile`. Loaded into memory at start-up. |
| `.id` file | The 1 KB drive identity (geometry) for `.img` disks. Named by `idefilei`. |
| `.img` file | The CP/M disk image. Named by `idefile`. |
| `diskdefs` | Disk definitions for the FFS tools. See [DiskDefs/README.md](../DiskDefs/README.md). |

If the `/rc2040` directory does not exist the firmware stops with `SD DIR /rc2040 NOT FOUND` (see [Troubleshooting](#14-troubleshooting)).

The file formats match the RC2014 Micro SD Card module, so the same disk images work in both. The RC2014 module reads the root of the card, so copy the contents of `rc2040` to the root when moving a card between them.

## 3. Configuration file (rc2040.ini)

`rc2040.ini` is a classic ini file in the `/rc2040` directory. Section names are in square brackets. Lines starting with `#` are ignored. Values may be quoted. Trailing `;` and `//` comments are accepted in the sample file.

### Sample

```ini
[IDE]
ide = 1 ;
idefilei = "CPMIDE.id";
idefile = "CPM Inc Transient Apps SIO2.img";

[ROM]
a13 = 0;
a14 = 1;
a15 = 0;
romfile = "24886009.BIN";
romsize=0x4000;

[CONSOLE]
port = 1;

[EMULATION]
serialtype = 1;
inidesc="24886009 SIO CPM TA";

[SPEED]
overclock = 250;
```

### Option reference

| Section | Key | Default | Meaning |
|---|---|---|---|
| `IDE` | `ide` | 1 | 1 enables the IDE/CF disk, 0 disables it. |
| `IDE` | `iscf` | 0 | 0 = separate `.id` and `.img` files. 1 = CF-format image with its header inside the file (no `.id` file). |
| `IDE` | `idefilei` | (none) | The `.id` identity file. Used when `iscf` is 0. |
| `IDE` | `idefile` | (none) | The disk image file. |
| `ROM` | `romfile` | `XXXXXXXXXX.BIN` | ROM image file name. The default does not exist, so set this. |
| `ROM` | `romsize` | `0x2000` | Number of bytes to load from the ROM file. The sample uses `0x4000`. |
| `ROM` | `a13`, `a14`, `a15` | 0 | ROM bank select bits (see [Memory map](#6-memory-map-and-rom-selection)). |
| `ROM` | `ovjump` | 0 | 1 = use the ini ROM bank and ignore the ROM switches. See the note below. |
| `ROM` | `ramonly` | 0 | 1 = load the ROM file as a 64 KB RAM image and switch the ROM off. |
| `ROM` | `jumpto` | 0 | Start address for the Z80 after reset. 0 means the normal reset vector. |
| `CONSOLE` | `port` | 1 | 0 = UART, 1 = USB serial. |
| `EMULATION` | `serialtype` | 0 | 0 = ACIA (6850), 1 = SIO/2. The ROM must match. |
| `EMULATION` | `inidesc` | `Default ini` | Text printed at start-up so you can tell which ini is loaded. |
| `SPEED` | `overclock` | 0 | Clock in MHz. 0 leaves the start-up clock (250 MHz) unchanged. |
| `DEBUG` | `trace` | 0 | Trace flags, see [Debugging](#13-debugging). |
| `DEBUG` | `watch` | 0 | Memory address. When the Z80 reads this address, the registers are printed. 0 disables it. |

Numbers can be decimal or hexadecimal (`0x4000`).

**Notes**

- If a switch board is fitted, the ROM switches and the console select switch override `a13`, `a14`, `a15` and `port` (see [Switches, buttons and LEDs](#5-switches-buttons-and-leds)). Setting `ovjump = 1` stops that. It also means the buttons and the PCB LED are not set up, so they do not work in that mode.
- Port numbers for the optional hardware can be given in a `[PORT]` section, but see [Known quirks](#15-known-quirks) before relying on it.

## 4. Console and serial ports

| | |
|---|---|
| Settings | 115200 baud, 8 data bits, no parity, 1 stop bit |
| Delay | 3 ms per character and 3 ms per line (1 ms and 3 ms when the clock is 250 MHz) |
| UART pins | GPIO0 (TX) and GPIO1 (RX) |
| USB | The Pico's USB serial (CDC) port |

- Until the ini file has been read, start-up messages go to **both** USB and UART. After that they go only to the selected console.
- With `port = 1` (USB) the emulator **waits for a terminal to open the USB serial port** before it starts the Z80. If nothing appears, check that your terminal program has the port open.
- With `port = 0` (UART) it starts without waiting.
- The ROM and the serial type must agree: an SIO ROM needs `serialtype = 1` and an ACIA ROM needs `serialtype = 0`.

## 5. Switches, buttons and LEDs

The RC2040 PCB has optional switches, three buttons and an LED. If you do not fit them, everything is set by the ini file.

**Detecting the switch board.** GPIO22 is read at start-up with a pull-up. If it is pulled **low**, the switch board is assumed to be fitted. If it is left high, the message `No Switches, no settings changed` is printed and the ini values are used.

When the switch board is detected:

| Item | GPIO | Behaviour |
|---|---|---|
| ROM address A13 | 10 | High adds 1 to the ROM bank. |
| ROM address A14 | 11 | High adds 2 to the ROM bank. |
| ROM address A15 | 12 | High adds 4 to the ROM bank. |
| Console select | 13 | High = USB, low = UART. |
| RESET button | 7 | Active low. Prints a reset banner and the Z80 registers, then resets the Z80. |
| AUX button | 8 | Active low. Starts file transfer mode (see [FFS](#11-fast-file-serial-transfer-ffs)). Needs `ENABLEFFS` (default). |
| DUMP button | 9 | Active low. Prints the 64 KB of memory as hex on the console. See [Known quirks](#15-known-quirks) about `DUMP.BIN`. |
| PCB LED | 6 | On while in file transfer mode. |
| Pico LED | board LED | Flashes during start-up. Stays on if the SD card cannot be initialised. |

## 6. Memory map and ROM selection

- 64 KB of RAM (0000 to FFFF).
- A 32 KB ROM window overlays the **bottom** of memory (0000 to 7FFF) while the ROM is enabled. Writes to that range are ignored. Above it, everything is RAM.
- The ROM is enabled at reset. A write to **any port from 0x38 to 0x3F** toggles the ROM in and out, like the RC2014 pageable ROM card. With the ROM out, all 64 KB is RAM.

**ROM bank.** The ROM file can hold several ROM images. `romsize` bytes are loaded from an offset of `0x2000 × bank` into the file, where the bank is 0 to 7 and is built from the A13, A14 and A15 bits (A13 = 1, A14 = 2, A15 = 4). The sample ini uses bank 2 (`a14 = 1`), which is offset `0x4000`.

**RAM-only mode.** With `ramonly = 1` the whole ROM file (up to 64 KB) is loaded straight into RAM and the ROM is disabled. This suits images that carry their own bootstrap. Combine it with `jumpto` to start at a specific address.

## 7. Disks

The emulated IDE controller (ports 0x10 to 0x17) works on files on the SD card. Disk images are in one of two formats:

| Format | `iscf` | Files | Notes |
|---|---|---|---|
| IMG | 0 | `.id` file plus `.img` file | The geometry is assumed to be standard, and the 1 KB `.id` file gives the drive identity. External tools work with this format. |
| CF | 1 | One file | The format designed by Grant Searle. A 1 KB header inside the file describes the CP/M drives A to P. |

Set `idefilei` and `idefile` in the ini file. If the `.id` file or the image cannot be opened, the firmware prints `Error IDE ident file Open Fail` or `Error IDE Data Open Fail` and disables the IDE.

More detail is in [IDE CPM File format.md](../IDE%20CPM%20File%20format.md) and [cmptools.md](../cmptools.md), which describe tools such as CP/M Disk Manager and cpmtools. Disk definitions for those tools are in the [DiskDefs](../DiskDefs) folder.

## 8. I/O port map

Ports are 8 bits wide. Reading a port that nothing uses returns `0x78`.

| Port | Device | Notes |
|---|---|---|
| 0x00 | 8-bit GPIO port | See [section 10](#10-neopixels-and-the-8-bit-port). |
| 0x10 to 0x17 | IDE / CF disk | Present when `ide = 1`. |
| 0x28 | SP0256-AL2 speech | Write an allophone (0 to 63). Reads non-zero while speaking. |
| 0x29 | Beeper | Write a MIDI note (1 to 127). 0 or 128 and above silences it. |
| 0x2A | SP0256 frequency | Playback frequency of the speech, as a MIDI note number (0 to 127). The default is 90. |
| 0x38 to 0x3F | ROM page toggle | Any write toggles the ROM in and out. The top address bit is ignored, so 0xB8 to 0xBF does the same where nothing else uses those ports. |
| 0x40 to 0x47 | NeoPixels | Ports 64 to 71. See [Neopixel.md](../Neopixel.md). |
| 0x80 to 0x87 | SIO/2 serial | Used when `serialtype = 1`. |
| 0x80 to 0xBF | ACIA (6850) serial | Used when `serialtype = 0`. |
| 0xFD | Trace low byte | Write to set the trace flags at run time. |
| 0xFE | Trace high byte | Write to set the trace flags at run time. |

The speech and beeper ports were moved to 0x28 and 0x29 to avoid a clash with the paging register. Older software that used ports 30 and 31 needs updating.

Code for a 16C550 UART at 0xA0 to 0xA7 exists but is not switched on by any ini option.

## 9. Sound

Sound is output on **GPIO14 and GPIO15**. GPIO15 is the inverse of GPIO14, so a high-impedance speaker or piezo can go directly across the two pins. For a louder, cleaner sound use a low-pass filter and an amplifier, for example amplified PC speakers.

**Beeper (port 0x29).** A background tone generator. Write a MIDI note number from 1 to 127 to play it. Write 0, or a value of 128 or more, to stop.

**SP0256-AL2 (port 0x28).** An emulation of the speech chip. Write an allophone number from 0 to 63 to play it. Reading the port gives a non-zero value while the chip is still playing. See the [SP0256-AL2 emulation notes](https://github.com/ExtremeElectronics/SP0256-AL2-Pico-Emulation-Detail) and the BASIC examples in the [BASIC Examples](../BASIC%20Examples) folder.

## 10. NeoPixels and the 8-bit port

**NeoPixels.** WS2812 or WS2811 LEDs (RGB) connect to GPIO28. For RGBW LEDs set `RGBW` to 1 in `RC2040.c` and rebuild. The ports are 64 to 71 (0x40 to 0x47).

- Set a colour with red on port 69, green on port 70 and blue on port 71.
- Write the LED number to port 67 to apply that colour to that LED.
- Port 64 is data and port 65 is the command port. For example, write the number of pixels to port 64 and then command 5 to port 65. The maximum is 128.

The full list of commands is in [Neopixel.md](../Neopixel.md).

**8-bit port (port 0x00).** Eight GPIO pins can be driven from the Z80:

- `OUT (0), value` makes the pins outputs and sets them to `value`.
- `IN A, (0)` makes the pins inputs with pull-ups and returns their state.

Bit 0 is the first pin in the list in the [GPIO pin map](#12-gpio-pin-map).

## 11. Fast File Serial transfer (FFS)

FFS lets a PC copy files to and from the CP/M disk image on the SD card, list directories and delete files, **without stopping the emulation**.

1. Put a `diskdefs` file (see [DiskDefs](../DiskDefs)) in `/rc2040` on the SD card.
2. Press the **AUX** button. The USB serial port is freed for file transfer and the PCB LED comes on. It works best with the terminal on the UART and the file transfer on USB.
3. Run the transfer programs from the [RC20XX-file-transfer-programs](https://github.com/ExtremeElectronics/RC20XX-file-transfer-programs) project (Python 3) on the PC.
4. Run `EXIT-RC20xx.py` to return to the emulation. The LED goes off.

CP/M does not notice files added behind its back. If you changed the drive you are logged into, switch to another drive and back to see the changes.

Typical speeds are around 15 KB/s to the card and 52 KB/s from it. FFS needs the switch board to be detected (the AUX button is only read then). It does not work on the R2 PCB release. R1 and R2.01 are fine.

More detail is in [SerialCPMtools.md](../SerialCPMtools.md).

## 12. GPIO pin map

GPIO numbers, not physical pin numbers.

| GPIO | Function |
|---|---|
| 0 | UART TX |
| 1 | UART RX |
| 2, 3, 4, 5 | 8-bit port bits 0 to 3 |
| 6 | PCB LED |
| 7 | RESET button |
| 8 | AUX button |
| 9 | DUMP button |
| 10, 11, 12 | ROM switches A13, A14, A15 |
| 13 | Console select (USB/UART) |
| 14, 15 | Sound (15 is inverted from 14) |
| 16 | SD card MISO |
| 17 | SD card CS |
| 18 | SD card SCK |
| 19 | SD card MOSI |
| 20, 21 | 8-bit port bits 4 and 5 |
| 22 | Switch board detect (low = fitted) |
| 25 | Pico on-board LED |
| 26, 27 | 8-bit port bits 6 and 7 |
| 28 | NeoPixel data |

The SD card uses SPI0. The pin numbers are `SD_PIN_*` in `RC2040.c`. The 8-bit port pins are `PIOAp[]`. See [GPIO settings.md](../GPIO%20settings.md) for where each is defined.

## 13. Debugging

Trace output goes to the console. Set the trace flags in the ini file (`DEBUG`, `trace`), or at run time by writing the low byte to port 0xFD and the high byte to port 0xFE. Add the values together to enable several.

| Value | Flag |
|---|---|
| 0x000001 | `TRACE_MEM` - memory reads and writes |
| 0x000002 | `TRACE_IO` - I/O port reads and writes |
| 0x000004 | `TRACE_ROM` - ROM switched in and out |
| 0x000008 | `TRACE_UNK` - accesses to unknown ports |
| 0x000010 | `TRACE_CPU` - Z80 instructions (slow) |
| 0x000080 | `TRACE_SIO` - SIO serial |
| 0x000400 | `TRACE_IRQ` - interrupts |
| 0x002000 | `TRACE_IDE` - IDE disk |
| 0x000020, 0x000040, 0x000100, 0x000200, 0x000800, 0x001000, 0x004000, 0x008000, 0x010000, 0x020000, 0x040000, 0x080000 | `TRACE_512`, `TRACE_RTC`, `TRACE_CTC`, `TRACE_CPLD`, `TRACE_UART`, `TRACE_Z84C15`, `TRACE_SPI`, `TRACE_SD`, `TRACE_PPIDE`, `TRACE_COPRO`, `TRACE_COPRO_IO`, `TRACE_TMS9918A` - inherited from the original emulator, see the source for what each one prints |

Several of these flags belong to hardware that RC2040 does not emulate. They are kept from the original code.

Tracing slows the emulation, `TRACE_CPU` and `TRACE_MEM` most of all. `DEBUG:watch` prints the Z80 registers whenever the given address is read.

## 14. Troubleshooting

| Symptom | Cause and fix |
|---|---|
| `SD INIT FAIL`, Pico LED stays on, nothing else happens | The SD card was not found. Check the wiring on GPIO16 to GPIO19, that the card is FAT32, and the card seating. Some cards are happier at a lower SPI speed. |
| `SD DIR /rc2040 NOT FOUND` | The card works but has no `rc2040` directory in its root. Copy the `rc2040` folder to the root. |
| Nothing appears on the terminal, `port = 1` | The emulator waits for the USB serial port to be opened. Open the port in your terminal program. |
| Nothing appears, `port = 0` | Check the UART wiring, the baud rate (115200) and the TX/RX connections. |
| Error naming `XXXXXXXXXX.BIN`, or a file open error | `rc2040.ini` is missing, or `romfile` names a file that is not in `/rc2040`. |
| ROM starts but no characters echo | The `serialtype` does not match the ROM. SIO ROM = 1, ACIA ROM = 0. |
| `Error IDE ident file Open Fail` or `Error IDE Data Open Fail` | The `.id` or `.img` name in the ini is wrong, or the file is not in `/rc2040`. File names with spaces must be in quotes. |
| Random SD read errors, or files that fail to open | The SD clock may be too fast for the card or wiring. The default is 25 MHz. Rebuild with a lower value (for example `-DSD_CLK_FAST=12`), check the wiring, or try another card. |
| Buttons do nothing | The buttons only work when the switch board is detected on GPIO22, and not when `ovjump = 1`. |
| Settings in `[PORT]` have no effect | See [Known quirks](#15-known-quirks). |

## 15. Known quirks

These are in the current code. They are listed so you know about them, not as fixes.

- **`[PORT]` ini keys.** The code looks the keys up as `[PORT]:pioa`, `[PORT]:spo256`, `[PORT]:spo256freq`, `[PORT]:beep` and `[PORT]:Neo`. The ini parser stores keys as `port:pioa` and so on, so these lookups appear never to match and the defaults are always used (8-bit port at 0x00, speech 0x28, speech frequency 0x2A, beeper 0x29, NeoPixels 0x40). If you need different ports, change the defaults in `RC2040.c`.
- **8-bit port cannot be disabled.** Because the `pioa` setting is not applied, the 8-bit port is always initialised. Do not use GPIO pins in `PIOAp[]` for anything else.
- **`DUMP.BIN` is not written.** The DUMP button is meant to save the memory image to `DUMP.BIN` on the SD card as well as printing it. The code only writes the file when the SD mount result is non-zero, which is never the case once the card is working, so only the console dump happens.
- **`ovjump = 1`** also leaves the buttons and PCB LED unconfigured, as the switch handling is skipped.
- **Missing ini file.** If `rc2040.ini` is missing, the built-in defaults name a ROM that does not exist, so the system does not start.
- **FFS** does not work on the R2 PCB release.
- **Neopixel.md** mentions a `WRGB` setting. In the code the option is called `RGBW`.
