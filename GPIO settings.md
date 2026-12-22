# GPIO pin definitions 
### and where to change them 

The RC2040 was never intended to be board agnostic, but people have asked so....

## Where the GPIO pins are defined. 
Yes this should all be in one place....

## SD Card
The SD card uses SPI0 on GPIO16–19 with either the current no-OS-FatFS library or the bundled legacy `pico_fatfs-main` library. Select the driver at CMake configure time with `-DUSE_LEGACY_SD_LIBRARY=ON`; the default (`OFF`) selects the current library. Both drivers use the pins below. The current library pin configuration is in `sd_card_config.c`, and the legacy configuration is in `pico_fatfs-main/tf_card.c`:

| Signal | GPIO |
|---|---:|
| MISO | 16 |
| CS | 17 |
| SCK | 18 |
| MOSI | 19 |

MISO, SCK and MOSI must be valid pins for the SPI module used (spi0 here);
CS can be any GPIO. `SD_CLK_FAST` sets the post-initialization SPI clock in MHz for either driver. See [BUILDING.md](BUILDING.md#4-cmake-options) for the CMake option and build example.

## Sound
The speaker pins, have two defines near the top of RC2040.c 
#define soundIO1 15
#define soundIO2 14

These must be on the same PWMslice

## 8 bit Port
The pins for the 8 bit port are defined in an array near the top of RC2040.c

uint8_t PIOAp[]={2,3,4,5,20,21,26,27};

(GPIO16-19 are used by the SD card.)

## Serial
near the top of the RC2040.c
/* Real UART setup*/

#define UART_TX_PIN 0
#define UART_RX_PIN 1

these ofcourse need to be valid Tx/Rx pins to work. and 
#define UART_ID uart0

needs to point to the serial module used.

