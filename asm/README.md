# Z80 assembly examples

## `ledcount.asm`

A CP/M `.COM` example for the RC2040's four-bit LED output latch at port `30H`. It counts from 0 to 15, with bit 0 driving GP2 and bit 3 driving GP5, and repeats. The delay loop is tuned for about one second per value at a nominal 3.64 MHz emulated Z80 rate; actual timing varies with emulator speed and configuration.

Assemble `ledcount.asm` with your preferred Z80 assembler, place the resulting `LEDCOUNT.COM` on a CP/M disk, and run it with:

```text
A>LEDCOUNT
```

Reset the emulator to stop the continuously looping program.
