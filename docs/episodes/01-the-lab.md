# Episode 1 — The lab & reproducing Ubuntu's Pi 4 kernel

**Runtime target:** 10–12 min · **Status:** baseline captured; rebuild shots pending · **Deliverables:** [`docs/00-baseline.md`](../00-baseline.md), `docs/01-rebuild.md`, `containers/ubuntu-kernel.Dockerfile`, `scripts/build.sh`

> Logline: _Before I can hunt and patch a real bug in Ubuntu's kernel, I need a lab where I can see a board boot from byte zero — and prove I can reproduce Canonical's exact `7.0.0-1024-raspi` build myself._

This episode has two jobs:

1. **Establish the baseline** on real hardware (`7.0.0-1017` → `7.0.0-1024-raspi` via `piboot-try`, `ttyS0` serial console, plus the real first-boot surprises).
2. **Close the build loop** by cross-compiling `Ubuntu-raspi-7.0.0-1024.24` in an Ubuntu 26.04 container and booting our own `.deb` on the Pi 4.

---

## Footage & artefact audit

| Material                                                   | Status       | In the edit | Note                                                                              |
| ---------------------------------------------------------- | ------------ | ----------- | --------------------------------------------------------------------------------- |
| **Baseline logs (`01-first-boot.log`, `02-baseline.log`)** | **captured** | **60 s**    | Real `7.0.0-1017` → `7.0.0-1024` `tryboot` transition                             |
| **Seed & network control test**                            | **captured** | **30 s**    | Inert root `cmdline.txt`, `netplan` race, `ufw` fix                               |
| `pacman` / `git clone` / `podman build`                    | timelapse    | 4 s         | Never show real time                                                              |
| Hardware pan & UART wiring close-ups                       | camera       | 45 s        | Pin numbers readable, 3.3V warning, recovery card                                 |
| **Container cross-build (`scripts/build.sh`)**             | **pending**  | **45 s**    | `ubuntu:26.04` container, `ccache`, `debian/rules`, `.deb`s                       |
| **Install + `piboot-try` + custom `uname -a`**             | **pending**  | **60 s**    | Same `7.0.0-1024-raspi` version, our build stamp                                  |
| **Bug-hunting teaser (Ep 2 setup)**                        | **pending**  | **25 s**    | Show `brcmfmac` / `numa` leads already in `dmesg` + next step (`KASAN`/`lockdep`) |

---

## Timed skeleton

Key lines are beats, not final script. Keep it tight: hiring managers skim, so cut dead air.

| Time  | Beat                     | On screen                                           | Say (beat)                                                                                                                                                                                      |
| ----- | ------------------------ | --------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 0:00  | Cold open                | serial log scrolling (`01-first-boot.log`)          | "This is a Raspberry Pi 4 booting Ubuntu 26.04 over one wire. By the end of this series, I'm sending a real patch to the team that builds this kernel — and showing you their review."          |
| 0:25  | Title + plan             | graphic: 4 boxes → 1 patch                          | "Four episodes. Build the kernel, hunt a real bug, submit the fix upstream and to Ubuntu, survive code review."                                                                                 |
| 0:50  | Lab & wiring             | Pi 4B, FT232H, recovery SD                          | "Two SD cards — this stock one stays untouched. Three wires to the FT232H: ground, TX, RX. Three point three volts only."                                                                       |
| 1:40  | Trusting the path        | seed files + `ufw` fix + phone                      | "Before blaming the Pi, prove the laptop AP works with a phone. Same instance ID in `meta-data` and root `cmdline.txt` — except `os_prefix=current/` makes the root `cmdline.txt` inert."       |
| 2:30  | First boot surprises     | `01-first-boot.log` + `02-baseline.log`             | "First surprise: `wlan0` didn't come up on first boot. Second: `unattended-upgrades` grabbed `7.0.0-1024` before I could, and `piboot-try` took two reboots with `1 tryboot` to flip A/B sets." |
| 3:30  | The baseline             | `uname -a`, `ttyS0`, `CONFIG_GDB_SCRIPTS=y`         | "`7.0.0-1024-raspi`, mini-UART on `ttyS0`, firmware-direct boot. That's the exact kernel I have to reproduce."                                                                                  |
| 4:20  | Why a container          | `ubuntu-kernel.Dockerfile` + `scripts/build.sh`     | "Host is Arch; packaging runs in an Ubuntu 26.04 container so `debhelper` and `gcc-aarch64-linux-gnu` match Canonical's buildds. `ccache` keeps warm rebuilds under ten minutes."               |
| 5:45  | Building `7.0.0-1024.24` | `debian/rules build` + `binary` timelapse → `.deb`s | "Sync `work/resolute` to `Ubuntu-raspi-7.0.0-1024.24`, build the `raspi` flavour, and inspect the `.deb`s with `dpkg-deb`."                                                                     |
| 7:15  | Install & A/B swap       | `scp`, `dpkg -i`, `03-rebuild-boot.log`             | "`piboot-try` stages the new kernel in `current/` and keeps stock `1024` in `old/` as our safety net. Reboot over serial."                                                                      |
| 8:30  | The payoff               | `uname -a` over serial                              | "Same `7.0.0-1024-raspi` release, my build timestamp, my machine. And it boots cleanly."                                                                                                        |
| 9:15  | What's next (Ep 2)       | `dmesg` lines (`brcmfmac`, `numa`) + `KASAN` config | "Even on boot one, `dmesg` already gave us leads — and now that the build loop works, episode two turns on `KASAN` and `lockdep` to hunt a real bug."                                           |
| 10:00 | End card                 | repo link                                           | "Logs, baseline, and build scripts in the repo."                                                                                                                                                |

**The four moments that must land:**

1. **The real surprises (2:30)** — don't pretend first boot was spotless; show the `wlan0` race and `tryboot` A/B flip honestly.
2. **The stock `uname -a` vs rebuilt `uname -a` (3:30 & 8:30)** — full screen, readable font.
3. **Why containerised packaging (4:20)** — proves you care about reproducible Debian/Ubuntu kernel builds, not just `make Image`.
4. **The Ep 2 hook (9:15)** — pivoting directly from "it builds" to real bug hunting.

---

## Shot list (remaining + edit)

| #   | Shot                                                        | Type           | Len  | Notes                                      | Done |
| --- | ----------------------------------------------------------- | -------------- | ---- | ------------------------------------------ | ---- |
| 1   | Serial log scrolling (`01-first-boot.log`), full screen     | screen         | 20 s | 1080p60, large font, dark theme            | [ ]  |
| 2   | Hardware pan: Pi 4B, PSU, FT232H, 2 SD cards                | camera         | 30 s | steady, clean desk                         | [ ]  |
| 3   | Recovery card labelled `"STOCK — DO NOT TOUCH"`             | camera         | 10 s |                                            | [ ]  |
| 4   | Wiring close-up + `assets/wiring.svg` overlay               | camera+graphic | 30 s | show pin numbers 6, 8, 10                  | [ ]  |
| 5   | Seed files + `ufw` fix + phone test                         | screen+camera  | 30 s | keep password redacted                     | [ ]  |
| 6   | Baseline `uname -a` + `02-baseline.log` `1 tryboot` line    | screen         | 20 s | highlight `7.0.0-1017` → `7.0.0-1024`      | [ ]  |
| 7   | `ubuntu-kernel.Dockerfile` + `scripts/build.sh` walkthrough | screen         | 40 s | explain `dpkg-architecture` + `ccache`     | [ ]  |
| 8   | `podman build` + `debian/rules` build timelapse             | screen         | 10 s | 20× speed, show `.deb` output              | [ ]  |
| 9   | `scp` + `dpkg -i` + `piboot-try` reboot over serial         | screen+serial  | 45 s | real serial output, no fake cuts           | [ ]  |
| 10  | Rebuilt `uname -a` on Pi + `docs/00-baseline.md` leads      | screen         | 35 s | sets up Ep 2 (`KASAN`/`lockdep`/LP triage) | [ ]  |

---

## On-camera commands (exactly these, nothing more)

**On the Pi, baseline proof (already captured in `docs/00-baseline.md`):**

```bash
uname -a
cat /proc/cmdline
dpkg -s linux-image-raspi | grep ^Version
rpi-eeprom-update
ls -la /boot/firmware
```

**On the host, container build (`scripts/build.sh`):**

```bash
git -C work/resolute fetch --tags origin master-next
podman build -t ubuntu-kernel-2604 containers/
./scripts/build.sh work/resolute
```

**On the Pi, install & verify rebuild:**

```bash
sudo dpkg -i linux-image-7.0.0-1024-raspi_*.deb linux-modules-7.0.0-1024-raspi_*.deb
sudo reboot
# over serial after reboot:
uname -a
```

---

## Field notes from capture (2026-12-01)

Keep these details accurate in the VO — they come straight from [`docs/00-baseline.md`](../00-baseline.md):

- **First boot (`7.0.0-1017-raspi`)** hit a silent `wlan0` down race (`optional: true` in netplan; `sudo netplan --debug apply` brought it up, and [`scripts/sanitize-log.py`](../../scripts/sanitize-log.py) stripped ANSI noise and redacted secrets from the raw capture).
- **Upgrade race:** `unattended-upgrades` upgraded `linux-image-raspi` to `7.0.0-1024.24` while checking `apt-cache policy`.
- **Two-reboot A/B swap:** First reboot stayed on `current/` (`7.0.0-1017`); `piboot-try-reboot.service` then issued `reboot: Restarting system with command '1 tryboot'` at 17 s and booted `7.0.0-1024`.
- **Serial device:** `/dev/serial0` does not exist on this image; `/proc/cmdline` uses `console=ttyS0,115200` (mini-UART; Bluetooth keeps `ttyAMA0`).
- **Inert root `cmdline.txt`:** `os_prefix=current/` in `config.txt` makes the firmware read `current/cmdline.txt` and ignore the root `cmdline.txt` containing `ds=nocloud;i=…`.

---

## If the host AP or Wi-Fi misbehaves on re-flash

### Pi side (`brcmfmac`)

1. Confirm `network-config` SSID matches the AP character-for-character and `hidden: true` was not injected by Imager.
2. `optional: true` means boot never waits for Wi-Fi; check `nmcli device status` or `sudo netplan --debug apply` (remember to sanitize serial logs afterwards).
3. Use 2.4 GHz ch 1–13 under `regdomain=ID` and `WPA2-PSK` (`wpa-psk`); avoid WPA3/SAE and DFS channels during bring-up.
4. Inspect `dmesg | grep -i brcmfmac` for firmware load and `reason=` codes.

### Host AP side

1. `ip -br a` on client → `10.42.0.x`?
2. `ping 10.42.0.1` → `dnsmasq` / AP alive?
3. `ping 1.1.1.1` → forwarding + NAT (`sysctl net.ipv4.ip_forward` = `1` while AP is up).
4. `ufw status verbose` → `ufw route allow in on wlan0 out on wlp98s0` if `DEFAULT_FORWARD_POLICY="DROP"`.

---

## Pre-publish checklist

- [x] Boot logs captured and sanitized to `docs/logs/01-first-boot.log` and `docs/logs/02-baseline.log`
- [x] `docs/00-baseline.md` filled in — no `TBD` left
- [x] Seed files captured in `docs/baseline/pre-boot/` with password/hash redacted
- [ ] `work/resolute` updated to `Ubuntu-raspi-7.0.0-1024.24`
- [ ] `containers/ubuntu-kernel.Dockerfile`, `scripts/build.sh`, `scripts/install.sh` committed
- [ ] Rebuilt `7.0.0-1024-raspi` booted over UART (`docs/logs/03-rebuild-boot.log`) and `docs/01-rebuild.md` written
- [ ] Repo pushed, `README.md` status updated, no unredacted secrets in tracked logs
- [ ] Chapters in YouTube description match the final edit
