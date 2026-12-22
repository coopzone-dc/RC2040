
# Select your processor. or use the command line 

# cmake -DPICO_PLATFORM=rp2040 ..
# or
# cmake -DPICO_PLATFORM=rp2040 ..

#  set(PICO_PLATFORM rp2350)
#  set(PICO_PLATFORM rp2040)

string(APPEND CMAKE_EXE_LINKER_FLAGS "-Wl,--print-memory-usage")

  cmake_minimum_required(VERSION 3.13)

  include(pico_sdk_import.cmake)

  project(RC2040 C CXX ASM)
  set(CMAKE_C_STANDARD 11)
  set(CMAKE_CXX_STANDARD 17)

  pico_sdk_init()

  option(USE_LEGACY_SD_LIBRARY "Use the legacy Pico FatFs SD library (for cards under 2GB)" OFF)
  if(USE_LEGACY_SD_LIBRARY)
    add_subdirectory(pico_fatfs-main)
    set(SD_LIBRARY_TARGET pico_fatfs)
  else()
    add_subdirectory(no-OS-FatFS-SD-SDIO-SPI-RPi-Pico/src)
    set(SD_LIBRARY_TARGET no-OS-FatFS-SD-SDIO-SPI-RPi-Pico)
  endif()

  add_subdirectory(libz80)
  link_directories(libz80)

  add_executable(RC2040
	RC2040.c 
        ide.c 
        z80dis.c 
        acia.c
        dictionary.c
	iniparser.c
	
   #cpm tools
        cpmfs.c
        device_sdfs.c
	cpmcp.c
	cpmls.c
   #encoding	
	base64endecode.c	

   #FFS
	serialfile.c
  )

  # neopixel
  pico_generate_pio_header(RC2040  ${CMAKE_CURRENT_LIST_DIR}/ws2812.pio)

  if(NOT USE_LEGACY_SD_LIBRARY)
    target_sources(RC2040 PRIVATE sd_card_config.c)
  endif()

  # Add the standard library and FatFS/SPI to the build
  target_link_libraries(RC2040 
    pico_multicore
    hardware_gpio 
    hardware_pwm
    pico_stdlib
    hardware_pio 
    hardware_dma 
    hardware_irq
    hardware_flash
    hardware_spi
    ${SD_LIBRARY_TARGET}
    libz80
  )

  pico_enable_stdio_usb(RC2040 1)
  pico_enable_stdio_uart(RC2040 1)

  pico_add_extra_outputs(RC2040)

# reset on baudreate change
  add_compile_definitions(PICO_STDIO_USB_ENABLE_RESET_VIA_BAUD_RATE=1)

# bootloader on double reset.
  add_compile_definitions(PICO_STDIO_USB_ENABLE_RESET_VIA_VENDOR_INTERFACE=0)

# SD card SPI clock in MHz, used after the card is initialised.
# Default 25MHz (the normal SPI mode limit). Override with e.g. cmake -DSD_CLK_FAST=12 ..
  set(SD_CLK_FAST 25 CACHE STRING "SD card SPI clock in MHz after initialisation")
  if(NOT SD_CLK_FAST MATCHES "^[0-9]+$")
    message(FATAL_ERROR "SD_CLK_FAST must be a whole number of MHz, got '${SD_CLK_FAST}'")
  endif()
  add_compile_definitions(SD_CLK_FAST_MHZ=${SD_CLK_FAST})
  if(USE_LEGACY_SD_LIBRARY)
    add_compile_definitions(SD_CLK_FAST=${SD_CLK_FAST}000000)
  endif()

