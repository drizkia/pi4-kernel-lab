# 00 — Baseline: the known-good state

Captured **before** any kernel work. Episode 2 has to reproduce this exact state, and every later
claim of "it broke" is measured against this file.

- **Captured on:** `TBD` (date, e.g. 2026-11-03)
- **Board:** Raspberry Pi 4B, `TBD` GB RAM
- **Image:** `ubuntu-26.04-preinstalled-server-arm64+raspi.img.xz`
- **Log:** `docs/logs/TBD-baseline.log` (the post-upgrade boot, not the first boot)

## Key facts

| Fact | Value |
|---|---|
| `uname -r` | `TBD` |
| Kernel package version | `TBD` (e.g. `7.0.0-1022.22`) |
| Flavour | `TBD` (`raspi`) |
| ABI suffix | `TBD` (`-raspi`) |
| `/proc/cmdline` | `TBD` |
| Console device | `TBD` — `ttyAMA0` = PL011, `ttyS0` = mini-UART |
| Boot path | `TBD` — firmware-direct or U-Boot? Evidence: |
| Boot EEPROM date | `TBD` (must be ≥ 2022-11-25) |
| `enable_uart` in `config.txt` | `TBD` |
| `disable-bt` in `config.txt` | `TBD` |
| `cmdline.txt` matches `/proc/cmdline` | `TBD` — if no, something else owns bootargs |
| Root filesystem | `TBD` (SD / USB SSD) |
| RAM | `TBD` |
| Idle temperature | `TBD` °C |

## Commands run

```bash
uname -a
cat /proc/cmdline
cat /proc/device-tree/model
cat /proc/device-tree/compatible
dpkg -s linux-image-raspi | grep ^Version
dpkg -l 'linux-*' | awk '/^ii/{print $2, $3}'
rpi-eeprom-update
ls -la /boot/firmware
cp /boot/config-$(uname -r) ~/baseline/config
cp /boot/firmware/config.txt /boot/firmware/cmdline.txt ~/baseline/ 2>/dev/null
free -h; df -h /; vcgencmd measure_temp
```

Copy the artefacts back to the host:

```bash
scp -r ubuntu@<pi>:baseline docs/baseline/
```

## Boot log

First 20 lines of the captured serial log:

```
TBD
```

Last 20 lines:

```
TBD
```

## What this proves

- The board boots a stock, unmodified Ubuntu 26.04 kernel.
- The serial console captures the whole boot, from the first byte.
- We know the exact version and tree tag that episode 2 must reproduce.

## Open questions

- [ ] Does `/boot/firmware/cmdline.txt` match `/proc/cmdline`? If not, U-Boot owns the bootargs. (Episode 3.)
- [ ] Is `CONFIG_GDB_SCRIPTS` set? `grep GDB_SCRIPTS /boot/config-$(uname -r)` — needed for `lx-*` in episode 7.
- [ ] Is `CONFIG_IKCONFIG_PROC` set? If yes, `/proc/config.gz` exists.
- [ ] Which DTB is actually loaded? Compare `/proc/device-tree/compatible` with `ls /boot/firmware/*.dtb`.
- [ ] Does `hciuart` fail after `dtoverlay=disable-bt`? Disable it if so.

## Next

Episode 2 reproduces this kernel from `linux-raspi` at tag `Ubuntu-raspi-<version>` and installs it
over the stock one. The version string must match; only the build stamp should differ.
