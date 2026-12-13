#ifndef BLE_NAME_H
#define BLE_NAME_H

#include <stdint.h>

// "GDFU 0x" + 7 hex digits + NUL.
#define BLE_NAME_SIZE 15

// Writes "GDFU 0x<tag>", where <tag> is the first 7 lowercase hex digits of
// SHA-256 over the 6 address bytes, MSB first (AA:BB:CC:DD:EE:FF order). The
// ESP32 proxy and the app derive the same tag.
void ble_name_format(char out[BLE_NAME_SIZE], const uint8_t addr_msb_first[6]);

#endif
