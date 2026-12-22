# Building RC2040

This guide covers building RC2040 for the Raspberry Pi Pico (RP2040) and Pico 2 (RP2350), every CMake option that matters, and the source-level switches. It is written from the current code (`CMakeLists.txt` and `RC2040.c`).

See also: [User guide](USER-GUIDE.md), [GPIO settings](../GPIO%20settings.md).

> The steps below were written from reading the build files. Check them with a test build on your own machine.

## 1. Prerequisites

On Debian/Ubuntu/Raspberry Pi OS:

```shell
sudo apt update
sudo apt install cmake gcc-arm-none-eabi libnewlib-arm-none-eabi build-essential libstdc++-arm-none-eabi-newlib
git clone -b master https://github.com/raspberrypi/pico-sdk.git
cd pico-sdk && git submodule update --init
export PICO_SDK_PATH=/path/to/pico-sdk
```

`pico_sdk_import.cmake` is already in the repository, so it does not need to be copied from the SDK.

## 2. Build

Use a separate build directory for each chip. CMake remembers `PICO_PLATFORM`, so reusing one directory for both chips gives confusing results.

```shell
cd RC2040

# Raspberry Pi Pico (RP2040)
mkdir build2040 && cd build2040
cmake -DPICO_PLATFORM=rp2040 .. && make -j4
cd ..

# Raspberry Pi Pico 2 (RP2350)
mkdir build2350 && cd build2350
cmake -DPICO_PLATFORM=rp2350 .. && make -j4
```

Output in each build directory: `RC2040.uf2` (the file to flash), plus `RC2040.bin`, `RC2040.hex`, `RC2040.elf` and the map and disassembly files.

At the end of linking the build prints a memory usage summary (`--print-memory-usage` is set in `CMakeLists.txt`).

## 3. Flashing

1. Hold the **BOOTSEL** button on the Pico while plugging it into USB.
2. Copy `RC2040.uf2` onto the `RPI-RP2` (Pico) or `RP2350` (Pico 2) drive that appears.
3. The board reboots into RC2040.

Because the firmware sets `PICO_STDIO_USB_ENABLE_RESET_VIA_BAUD_RATE=1`, opening the USB serial port at 1200 baud reboots the Pico into the bootloader, so you do not need to press BOOTSEL again for later updates.

## 4. CMake options

| Option | Values | Notes |
|---|---|---|
| `-DPICO_PLATFORM` | `rp2040` (Pico) or `rp2350` (Pico 2) | The main option. If unset, the SDK default (`rp2040`) is used. |
| `-DCMAKE_BUILD_TYPE` | `Release`, `Debug`, `RelWithDebInfo`, `MinSizeRel` | If unset, the Pico SDK uses `Release`. Use `Release` for normal use, because a `Debug` build is slower. |
| `-DPICO_SDK_PATH` | path | Alternative to the `PICO_SDK_PATH` environment variable. |
| `-DPICO_SDK_FETCH_FROM_GIT=ON` | on/off | Downloads the SDK during configuration if no path is set. `PICO_SDK_FETCH_FROM_GIT_PATH` chooses where it is put. |
| `-DPICO_BOARD` | e.g. `pico`, `pico2` | Optional. The default board is `pico`. |
| `-DUSE_LEGACY_SD_LIBRARY=ON` | on/off, default `OFF` | Select the bundled legacy `pico_fatfs-main` driver for older SD cards under 2 GB. Omit or set `OFF` to use the current submodule driver. |
| `-DSD_CLK_FAST` | whole number of MHz, default `25` | SPI clock for the SD card after initialisation. The library default is 50 MHz, which is above the normal SPI limit. Lower it (for example `-DSD_CLK_FAST=12`) if you see SD read errors. |

Example with everything explicit:

```shell
cmake -DPICO_SDK_PATH=$HOME/pico-sdk -DPICO_PLATFORM=rp2350 -DCMAKE_BUILD_TYPE=Release ..
```

To select the legacy driver, use a separate build directory or reconfigure with:

```shell
cmake -DUSE_LEGACY_SD_LIBRARY=ON ..
```

### Fixed in `CMakeLists.txt`

| Setting | Value |
|---|---|
| Language standards | C11, C++17 |
| Linker flag | `-Wl,--print-memory-usage` |
| Stdio | USB and UART both enabled |
| `PICO_STDIO_USB_ENABLE_RESET_VIA_BAUD_RATE` | 1 (1200 baud reset to bootloader) |
| `PICO_STDIO_USB_ENABLE_RESET_VIA_VENDOR_INTERFACE` | 0 |
| Linked libraries | `pico_multicore`, `pico_stdlib`, `hardware_gpio`, `hardware_pwm`, `hardware_pio`, `hardware_dma`, `hardware_irq`, `hardware_flash`, `hardware_spi`, selected SD library (`no-OS-FatFS-SD-SDIO-SPI-RPi-Pico` or `pico_fatfs`), `libz80` |
| Extra outputs | `.uf2`, `.bin`, `.hex`, map and disassembly (`pico_add_extra_outputs`) |

### Sub-projects

| Directory | Library | Notes |
|---|---|---|
| `libz80` | Z80 core | Compiled with `-Os`. Its hot code is placed in RAM (see below). |
| `no-OS-FatFS-SD-SDIO-SPI-RPi-Pico` | Current FatFs plus SD card SPI/SDIO driver, pinned as a Git submodule | Default driver. Initialize submodules when cloning (`git submodule update --init --recursive`). |
| `pico_fatfs-main` | Legacy Pico FatFs SD SPI driver | Bundled source selected with `-DUSE_LEGACY_SD_LIBRARY=ON`; configured for RC2040 GPIO16–19. |

## 5. Source-level switches (edited in `RC2040.c`)

These are edited in the source. They are not passed to CMake.

| Switch | Default | Effect |
|---|---|---|
| `ENABLEFFS` | defined | Enables Fast File Serial transfer from the AUX button. Comment it out to remove it. |
| `SD_BASE_DIR` | `"/rc2040"` | Directory on the SD card that every file is read from and written to. |
| `SD_PIN_MISO`, `SD_PIN_CS`, `SD_PIN_SCK`, `SD_PIN_MOSI` | 16, 17, 18, 19 | SD card pins on SPI0. MISO, SCK and MOSI must be valid SPI0 pins. CS can be any GPIO. |
| `PIOAp[]` | `{2,3,4,5,20,21,26,27}` | GPIO pins for the 8-bit port, bit 0 first. |
| `soundIO1`, `soundIO2` | 15, 14 | Speaker pins. They must be on the same PWM slice. |
| `UART_TX_PIN`, `UART_RX_PIN`, `UART_ID` | 0, 1, `uart0` | Hardware serial port. |
| `PIXEL_PIN`, `NUM_PIXELS`, `RGBW` | 28, 128, 0 | NeoPixel data pin, maximum pixel count, and RGBW (1) or RGB (0) LEDs. |

All GPIO assignments are listed in the [user guide](USER-GUIDE.md#12-gpio-pin-map).

## 6. Performance notes

- The system clock is set to 250 MHz at start-up. `SPEED:overclock` in `rc2040.ini` can set a different value.
- The Z80 core (`libz80`) is compiled with `-Os`. Its main opcode handlers, helper functions and execute loop, plus the memory read/write callbacks in `RC2040.c`, are placed in RAM instead of flash. They are marked with `Z80_FAST` and `__not_in_flash_func`.
- The main opcode table is also kept in RAM.
- The instruction trace hook is only attached while `TRACE_CPU` tracing is on.
- If linking fails with a message that RAM has overflowed, there is too much code in RAM for the chip. Reduce what is marked `Z80_FAST`.

## 7. Troubleshooting the build

| Symptom | Likely cause |
|---|---|
| `PICO_SDK_PATH` not set / SDK not found | Export `PICO_SDK_PATH` or pass `-DPICO_SDK_PATH=...`. |
| `arm-none-eabi-gcc` not found | Install `gcc-arm-none-eabi` and `libnewlib-arm-none-eabi`. |
| Wrong chip after changing `PICO_PLATFORM` | Delete the build directory and start again. CMake caches the old value. |
| Cache points at a different SDK path | Delete the shipped `build` directory, if you have one, and run CMake in a fresh directory. |
| Link error: RAM overflowed | See section 6. |
