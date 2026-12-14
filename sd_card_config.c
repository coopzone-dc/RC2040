#include <stddef.h>
#include <stdint.h>
#include <stdbool.h>

#include "hw_config.h"

// RC2040 SD socket on SPI0. GPIO numbers are RP2040 GPIOs, not header pins.
static spi_t sd_spi = {
    .hw_inst = spi0,
    .sck_gpio = 18,
    .mosi_gpio = 19,
    .miso_gpio = 16,
    .baud_rate = SD_CLK_FAST_MHZ * 1000u * 1000u,
};

static sd_spi_if_t sd_spi_if = {
    .spi = &sd_spi,
    .ss_gpio = 17,
};

static sd_card_t sd_card = {
    .type = SD_IF_SPI,
    .spi_if_p = &sd_spi_if,
};

size_t sd_get_num(void) {
    return 1;
}

sd_card_t *sd_get_by_num(size_t num) {
    return num == 0 ? &sd_card : NULL;
}
