# 00 — Baseline: the known-good state

Captured **before** any kernel work. The rebuild step (`docs/01-rebuild.md`, closing Episode 1)
has to reproduce this exact state, and every later claim of "it broke" is measured against this
file.

Two captures, in this order:

| # | Log | When | Why |
|---|---|---|---|
| 1 | `docs/logs/01-first-boot.log` | first boot, over serial, on camera | proves the board and the wire work |
| 2 | `docs/logs/02-baseline.log` | boot **after** `apt full-upgrade` | this is the state the rebuild reproduces |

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

### What actually happened on 2026-12-01

Recorded because the deviations are the interesting part:

1. **The first boot came up with no network.** `wlan0` was `DOWN`. cloud-init had written
   `/etc/netplan/50-cloud-init.yaml`, but nothing applied it. `sudo netplan --debug apply` brought
   the interface up — and that debug output is what put the WiFi password into the serial log.
   `optional: true` means nothing waits and nothing retries, so the failure is silent. Every reboot
   since then autoconnects, so this was a first-boot race, not a steady-state defect.
2. **The kernel upgrade was not ours.** `unattended-upgrades` held the apt lock and installed
   `7.0.0-1024` while we were still reading `apt-cache policy`; the manual `full-upgrade` queued
   behind it.
3. **The A/B swap took two reboots.** The first reboot returned to `current/` = `7.0.0-1017`.
   `piboot-try-reboot.service` then issued `tryboot` at 17 s and booted `7.0.0-1024`.

- **Captured on:** 2026-12-01
- **Board:** Raspberry Pi 4B, 4 GB (3.7 GiB usable)
- **Image:** `ubuntu-26.04-preinstalled-server-arm64+raspi.img.xz`

## Key facts

| Fact | Value |
|---|---|
| `uname -r` | `7.0.0-1024-raspi` |
| Kernel package version | `7.0.0-1024.24` (`linux-image-raspi` → `linux-image-7.0.0-1024-raspi`) |
| Flavour | `raspi` |
| ABI suffix | `-raspi` |
| `/proc/cmdline` | `console=ttyS0,115200 … root=LABEL=writable rootfstype=ext4 panic=10 rootwait fixrtc`, plus ~15 arguments added by the firmware |
| Console device | `ttyS0` — mini-UART. The PL011 (`ttyAMA0`) stays with Bluetooth |
| Boot path | firmware-direct: `start4.elf` loads `current/vmlinuz`, no U-Boot. Evidence: `os_prefix=current/`, `tryboot_a_b=1`, and `piboot-try-reboot.service` issuing `tryboot` between the two kernels |
| Boot EEPROM date | 2026-05-17 (≥ 2022-11-25) |
| `enable_uart` in `config.txt` | yes |
| `disable-bt` in `config.txt` | no |
| Root `cmdline.txt` vs `current/cmdline.txt` | the root one is inert — its `ds=nocloud;i=…` never reaches `/proc/cmdline` |
| Does `current/cmdline.txt` match `/proc/cmdline` | no — the firmware expands `serial0`→`ttyS0` and prepends ~15 arguments |
| Root filesystem | SD, `/dev/mmcblk0p2`, 15 G (expanded from 4 G on first boot) |
| RAM | 3.7 GiB usable (4 GB board) |
| Idle temperature | 49.2 °C (`/sys/class/thermal/thermal_zone0/temp` = 49173); soft-throttle at 80 °C |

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

Confirm the network in the same session, so the serial log carries the proof. NetworkManager
reports `wlan0` as *unmanaged* on this image — netplan hands it to systemd-networkd — so ask
`networkctl`, not `nmcli`:

```bash
networkctl status wlan0
ip -br a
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

If `ip -br a` on the Pi shows `wlan0` **DOWN**, cloud-init wrote the config but nothing applied it.
This happened on the first boot. Fix it with:

```bash
sudo netplan apply
```

Use `--debug` only while diagnosing — it prints the WiFi password, and on a serial console that
means the password lands in your log.

### 3. Upgrade to the archive's current kernel — on the Pi

Record what you're leaving, so the doc can state the delta:

```bash
uname -r
dpkg -s linux-image-raspi | grep ^Version
```

Then take the kernel away from `unattended-upgrades`, or it will change under you and you cannot say
which version you baselined:

```bash
sudo systemctl stop unattended-upgrades
sudo systemctl mask unattended-upgrades
sudo systemctl disable --now apt-daily.timer apt-daily-upgrade.timer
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
{ vcgencmd measure_temp 2>/dev/null || cat /sys/class/thermal/thermal_zone0/temp; } > temp.txt
ls -l /dev/ttyS0 /dev/ttyAMA0               > serial-devices.txt 2>&1
dmesg | grep -iE 'ttyS0|ttyAMA0'            > serial-dmesg.txt

ip -br a                                    > ip.txt
nmcli device status                         > nmcli-devices.txt
sudo journalctl -b -o short-monotonic       > journal-boot.txt
```

If `vcgencmd` is missing it fails on `/dev/vcio`; the sysfs value is the same number in
millidegrees, so divide by 1000. Do not install anything just to read a temperature.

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

Filled from `post-boot/` plus one follow-up reading on 2026-12-01.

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
`cmdline.txt` is the one the Imager wrote, and it is inert — its `ds=nocloud;i=…` never appears in
`/proc/cmdline`.

The diff is never empty: the firmware rewrites `serial0` to `ttyS0` and prepends about fifteen
arguments (`coherent_pool`, `numa_policy`, `vc_mem.*`, `smsc95xx.macaddr`, …). Expect that.

**Which UART am I on?**

```bash
ls -l /dev/ttyS0 /dev/ttyAMA0
```

`/dev/serial0` and `/dev/serial1` do **not** exist on this image — do not go looking for them.
`/proc/cmdline` says `console=ttyS0,115200`, so the console is the mini-UART and Bluetooth still
holds the PL011. `dmesg` confirms it with `fe215040.serial: ttyS0 at MMIO 0xfe215040`.

If you add `dtoverlay=disable-bt`, the console moves to `ttyAMA0` and the `console=` argument has
to change with it. Do not change both at once.

---

## Boot log

First 20 lines of `docs/logs/01-first-boot.log`:

```
[    0.000000] Booting Linux on physical CPU 0x0000000000 [0x410fd083]
[    0.000000] Linux version 7.0.0-1017-raspi (buildd@bos03-arm64-107) ... #17-Ubuntu SMP PREEMPT_DYNAMIC Fri Aug  7 16:13:24 UTC 2026 (Ubuntu 7.0.0-1017.17-raspi 7.0.12)
[    0.000000] KASLR enabled
[    0.000000] random: crng init done
[    0.000000] Machine model: Raspberry Pi 4 Model B Rev 1.1
[    0.000000] Malformed early option 'numa'
[    0.000000] efi: UEFI not found.
[    0.000000] Reserved memory: created CMA memory pool at 0x000000000a800000, size 512 MiB
[    0.000000] OF: reserved mem: initialized node linux,cma, compatible id shared-dma-pool
[    0.000000] OF: reserved mem: 0x000000000a800000..0x000000002a7fffff (524288 KiB) map reusable linux,cma
[    0.000000] OF: reserved mem: 0x000000003ef745e0..0x000000003ef749cb (0 KiB) nomap non-reusable nvram@0
[    0.000000] OF: reserved mem: 0x000000003ef743a0..0x000000003ef7459f (0 KiB) nomap non-reusable nvram@1
[    0.000000] NUMA: Faking a node at [mem 0x0000000000000000-0x00000000fbffffff]
[    0.000000] NODE_DATA(0) allocated [mem 0xfb7fd800-0xfb801d7f]
[    0.000000] Zone ranges:
[    0.000000]   DMA      [mem 0x0000000000000000-0x000000003fffffff]
[    0.000000]   DMA32    [mem 0x0000000040000000-0x00000000fbffffff]
[    0.000000]   Normal   empty
[    0.000000] Movable zone start for each node
[    0.000000] Early memory node ranges
```

The first userspace hand-off, 24 s later:

```
Ubuntu 26.04.1 LTS pi ttyS0

pi login: drizkia
```

The A/B transition is not in this log — it is in `docs/logs/02-baseline.log`, which opens with the
shutdown of `7.0.0-1017`, boots it once, then shows
`reboot: Restarting system with command '1 tryboot'` before booting `7.0.0-1024`.

---

## What this proves

- The board boots a stock, unmodified Ubuntu 26.04 kernel.
- The serial console captures the whole boot, from the first byte.
- We know the exact version (`7.0.0-1024-raspi`, `Ubuntu-raspi-7.0.0-1024.24`) that the container rebuild must reproduce.

## Answered

- **Does `current/cmdline.txt` match `/proc/cmdline`?** No. The firmware expands `serial0`→`ttyS0`
  and prepends ~15 arguments. The root `cmdline.txt` never reaches the kernel.
- **`CONFIG_GDB_SCRIPTS`?** `y`. `lx-*` debugging scripts are available if needed during bug hunting.
- **`CONFIG_IKCONFIG`?** Not set — no `/proc/config.gz`. Use `/boot/config-$(uname -r)`.
- **Which DTB?** `raspberrypi,4-model-b` / `brcm,bcm2711` → `bcm2711-rpi-4-b.dtb`.
- **Did the upgrade flip the A/B set?** Yes. `7.0.0-1017` → `7.0.0-1024` across two reboots, with a
  `reboot … '1 tryboot'` in between. `current/state` is `good`; `old/` holds the previous set.

## Leads for later episodes

- [ ] `ieee80211 phy0: brcmf_cfg80211_reg_notifier: Firmware rejected country setting` repeats while
      scanning, followed by `brcmf_set_channel … reason -52` for channels 12/13 and several 5 GHz
      channels. The AP still associates, so it is cosmetic today — and it is a concrete, repeatable
      defect on certified hardware.
- [ ] `Malformed early option 'numa'` on every boot: the firmware passes `numa=fake=2` and the kernel
      rejects it as an early option.
- [ ] The Imager writes `ds=nocloud;i=…` into the **root** `cmdline.txt`, which `os_prefix=current/`
      makes inert. Seen once on the first boot: `wlan0` down, no retry because of `optional: true`.
      Later reboots autoconnect, so this is a first-boot race rather than a steady-state bug — a
      fresh flash is needed to know whether it reproduces. If it does, the Imager should be writing
      `current/cmdline.txt`.

## Next

Reproduce this kernel from `linux-raspi` at tag `Ubuntu-raspi-7.0.0-1024.24` (`docs/01-rebuild.md`,
closing Episode 1) and install it over the stock one via `piboot-try`. The version string
(`7.0.0-1024-raspi`) must match; only the build stamp should differ. Then move straight to bug
hunting in Episode 2.
