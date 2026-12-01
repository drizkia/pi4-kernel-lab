# 00 — Baseline: the known-good state

Captured **before** any kernel work. Episode 2 has to reproduce this exact state, and every later
claim of "it broke" is measured against this file.

Two captures, in this order:

| # | Log | When | Why |
|---|---|---|---|
| 1 | `docs/logs/01-first-boot.log` | first boot, over serial, on camera | proves the board and the wire work |
| 2 | `docs/logs/02-baseline.log` | boot **after** `apt full-upgrade` | this is the state episode 2 reproduces |

The image ships a kernel older than the archive. The baseline is the **post-upgrade** kernel, for
three reasons:

- **The patch targets the live tree.** An SRU is written against the version currently in the
  archive. Build an older one and your diff context drifts, the reviewer asks you to rebase, and the
  work lands weeks later against code you no longer have in front of you.
- **The source is still available.** `apt-get source linux-raspi` resolves for the current version.
  A superseded version is gone from the package index — you'd be hunting a snapshot for a tree that
  no longer matters.
- **The config is the shipping config.** A build from an old tag carries old options, so a
  "reproduced" kernel wouldn't be the one users actually run.

Upgrading is reversible: `piboot-try` keeps the previous set in `old/`, and
`sudo piboot-try --restore-old` switches back. The first boot is evidence, not the baseline.

- **Captured on:** `TBD`
- **Board:** Raspberry Pi 4B, `TBD` GB RAM
- **Image:** `ubuntu-26.04-preinstalled-server-arm64+raspi.img.xz`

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
| Root `cmdline.txt` vs `current/cmdline.txt` | `TBD` — `os_prefix=current/` means the second is live |
| Does `current/cmdline.txt` match `/proc/cmdline` | `TBD` — if no, something else owns bootargs |
| Root filesystem | `TBD` (SD / USB SSD) |
| RAM | `TBD` |
| Idle temperature | `TBD` °C |

---

## Runbook

Episode 1 shoots steps 1–2. Steps 3–7 are off camera and land in this file.

### 0. Before power — on the host

```bash
cd ~/Data/pi4-kernel-lab
mkdir -p docs/logs
picocom -b 115200 --logfile docs/logs/01-first-boot.log /dev/ttyUSB0
```

Start this **before** applying power. The firmware lines are gone once they scroll past.

### 1. First boot — serial, on camera

Do not type. Let it run; cloud-init installs `avahi-daemon`, so expect 2–5 minutes of quiet.

At `pi login:`, log in as `drizkia`, then run the five on-camera commands:

```bash
uname -a
cat /proc/cmdline
dpkg -s linux-image-raspi | grep ^Version
rpi-eeprom-update
ls -la /boot/firmware
```

Confirm the network in the same session, so the serial log carries the proof:

```bash
nmcli device status
ping -c3 1.1.1.1
```

Leave picocom running — step 4 closes it cleanly before the reboot.

### 2. Find the Pi — on the host

```bash
sudo cat /var/lib/NetworkManager/dnsmasq-wlan0.leases
ping -c1 pi.local
ssh drizkia@pi.local
```

If `pi.local` doesn't resolve, use the address from the lease file. If neither works, the Pi booted
without the network (`optional: true` means it won't wait) — go back to the serial console.

### 3. Upgrade to the archive's current kernel — on the Pi

Record what you're leaving, so the doc can state the delta:

```bash
uname -r
dpkg -s linux-image-raspi | grep ^Version
```

Then upgrade — but **do not reboot yet**:

```bash
sudo timedatectl set-ntp true
timedatectl                      # clock must be sane before apt
sudo apt update
apt-cache policy linux-image-raspi      # what the archive offers
sudo apt full-upgrade -y
```

The clock matters: the Pi has no RTC, and a wrong clock makes apt complain about expired Release
files. The seed sets `Acquire::Check-Date "false"`, but fix the clock anyway — you want honest
timestamps in the log.

### 4. Swap the log, then reboot — on the host and the Pi

The logfile is fixed when picocom starts, and picocom appends. One file is one boot, so the split
happens here — and it has to happen **before** the reboot, or you lose the second boot's first
lines.

1. Quit the first session. `01-first-boot.log` is now complete and closed:

   ```
   C-a C-x
   ```

2. Start the second capture on the host:

   ```bash
   picocom -b 115200 --logfile docs/logs/02-baseline.log /dev/ttyUSB0
   ```

3. Reboot from the **SSH session**, not from the serial console — the new log is already running
   and will capture the shutdown, the firmware, and the whole second boot:

   ```bash
   sudo reboot
   ```

Only one picocom at a time: the port is locked (`USE_FLOCK`), so a second instance refuses to
start. That is the behaviour you want.

After it comes back, confirm the A/B swap happened:

```bash
uname -r
dpkg -s linux-image-raspi | grep ^Version
ls -la /boot/firmware/current /boot/firmware/old
cat /boot/firmware/current/state
```

Then log in on serial and continue.

### 5. Capture the baseline — on the Pi, over SSH

```bash
mkdir -p ~/baseline
cd ~/baseline

uname -a                                    > uname.txt
cat /proc/cmdline                           > cmdline-proc.txt
cat /proc/device-tree/model                 > model.txt; echo >> model.txt
tr '\0' '\n' < /proc/device-tree/compatible > compatible.txt

dpkg -s linux-image-raspi                   > dpkg-linux-image-raspi.txt
dpkg -l 'linux-*'                           > dpkg-linux-all.txt
rpi-eeprom-update                           > eeprom.txt 2>&1

ls -la /boot/firmware                       > boot-firmware-ls.txt
cp /boot/firmware/config.txt                 config.txt
cp /boot/firmware/cmdline.txt                cmdline-root.txt
cp /boot/firmware/current/cmdline.txt        cmdline-current.txt
cp /boot/firmware/autoboot.txt               autoboot.txt
cat /boot/firmware/current/state            > current-state.txt

cp /boot/config-$(uname -r)                  kernel-config
grep -E 'CONFIG_(GDB_SCRIPTS|IKCONFIG)' kernel-config > kernel-config-flags.txt

free -h                                     > free.txt
df -h /                                     > df.txt
vcgencmd measure_temp                       > temp.txt 2>&1
ls -l /dev/serial0 /dev/serial1             > serial-devices.txt 2>&1
dmesg | grep -iE 'ttyS0|ttyAMA0'            > serial-dmesg.txt

ip -br a                                    > ip.txt
nmcli device status                         > nmcli-devices.txt
sudo journalctl -b -o short-monotonic       > journal-boot.txt
```

If `vcgencmd` is missing, `sudo apt install raspi-utils` and re-run that one line.

### 6. Copy the artefacts home — on the host

```bash
# on the Pi
tar czf ~/baseline.tgz -C ~ baseline

# on the host
scp drizkia@pi.local:baseline.tgz /tmp/
mkdir -p docs/baseline/post-boot
tar xzf /tmp/baseline.tgz -C docs/baseline/post-boot --strip-components=1
```

`docs/baseline/pre-boot/` holds the card as flashed; `post-boot/` holds this. Compare the two —
`config.txt` and `cmdline-current.txt` should be identical unless the upgrade touched them.

### 7. Fill the table

Read the values out of `post-boot/` and replace every `TBD` above. Paste the first and last 20
lines of `01-first-boot.log` into the section below.

---

## Command reference

Everything in one block, for the two questions that keep coming back:

**Which cmdline is live?**

```bash
cat /proc/cmdline
diff <(tr ' ' '\n' < /proc/cmdline | sort) \
     <(tr ' ' '\n' < /boot/firmware/current/cmdline.txt | sort)
```

`os_prefix=current/` in `config.txt` means the firmware reads `current/cmdline.txt`. The root
`cmdline.txt` is the one the Imager wrote, and it is not what the kernel sees unless the diff says
so.

**Which UART am I on?**

```bash
ls -l /dev/serial0 /dev/serial1
```

`serial0` → `ttyS0` is the mini-UART (Bluetooth still holds the PL011). `serial0` → `ttyAMA0` means
`dtoverlay=disable-bt` is in effect. Do not change both at once.

---

## Boot log

First 20 lines of `docs/logs/01-first-boot.log`:

```
TBD
```

Last 20 lines:

```
TBD
```

---

## What this proves

- The board boots a stock, unmodified Ubuntu 26.04 kernel.
- The serial console captures the whole boot, from the first byte.
- We know the exact version and tree tag that episode 2 must reproduce.

## Open questions

- [ ] Does `current/cmdline.txt` match `/proc/cmdline`? If not, the bootloader is adding arguments. (Episode 3.)
- [ ] Is `CONFIG_GDB_SCRIPTS` set? Needed for `lx-*` in episode 7.
- [ ] Is `CONFIG_IKCONFIG_PROC` set? If yes, `/proc/config.gz` exists.
- [ ] Which DTB is actually loaded? Compare `/proc/device-tree/compatible` with `ls /boot/firmware/current/*.dtb`.
- [ ] Did `apt full-upgrade` replace the kernel, and did `piboot-try` flip `current/` and `old/`?

## Next

Episode 2 reproduces this kernel from `linux-raspi` at tag `Ubuntu-raspi-<version>` and installs it
over the stock one. The version string must match; only the build stamp should differ.
