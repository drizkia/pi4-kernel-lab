# Episode 1 — Voiceover Script

**Runtime target:** ~9–10 min · **Pace:** ~130–145 words/min (calm, clear, natural)  
**Source of truth:** [`01-the-lab.md`](01-the-lab.md), [`../00-baseline.md`](../00-baseline.md), [`../01-rebuild.md`](../01-rebuild.md)

**Reading tips for English practice:**

- Read short sentences in one breath. Stop briefly at `[pause]` (~0.5–1 s).
- Speak slightly slower than normal conversation — technical viewers prefer clarity over speed.
- Don't rush version numbers or flags. Say _"seven dot zero dot zero, dash ten twenty-four, raspi"_ clearly.
- Record one section at a time. You can always re-read a single paragraph if you stumble.

---

## 0:00 — Cold open

_(On screen: serial boot log scrolling from `01-first-boot.log`)_

This is a Raspberry Pi 4 booting Ubuntu 26.04 over a single serial wire. `[pause]`

No monitor. No keyboard. Just raw kernel output, straight from the very first line of boot. `[pause]`

By the end of this series, I'm going to find a real bug on this board, send a patch to the team that maintains this kernel, and show you exactly what they say in public code review.

---

## 0:25 — Title & the four-episode plan

_(On screen: graphic — 4 boxes leading to 1 patch)_

I'm keeping this series short and honest: four episodes. `[pause]`

Episode one: build the lab, capture a real baseline, and reproduce Ubuntu's exact Pi 4 kernel myself. `[pause]`

Episode two: turn on kernel debugging tools and hunt for a real bug. `[pause]`

Episode three: fix it, verify it on real hardware, and send the patch upstream and to Ubuntu. `[pause]`

And episode four: code review — what maintainers actually asked me to change.

---

## 0:50 — The lab & wiring

_(On screen: hardware pan — Pi 4B, PSU, FT232H, two SD cards)_

Here's the hardware. `[pause]`

A Raspberry Pi 4 Model B with four gigabytes of RAM, an official power supply, an FT232H USB-to-serial adapter, and a microSD cards. `[pause]`

_(On screen: wiring close-up + `assets/wiring.svg` overlay)_

Connecting serial is only three wires: ground to ground, TX to RX, and RX to TX. `[pause]`

And one important rule: three point three volts only — never connect five volts to the GPIO pins.

---

## 1:40 — Trusting the path first

_(On screen: seed files, `ufw` fix, phone connecting to hotspot)_

Since I don't have an Ethernet cable running to the router, my laptop acts as a Wi-Fi hotspot. `[pause]`

Before blaming the Pi for anything, I tested that hotspot with my phone. And it failed. `[pause]`

NAT was fine, IP forwarding was fine — my firewall's forward policy was dropping the traffic. One `ufw` route rule fixed it, and the phone loaded a page right away. Now the path is proven. `[pause]`

_(On screen: `meta-data` and root `cmdline.txt` side by side)_

Next, I checked the cloud-init seed files on the boot partition. The same instance ID appears in `meta-data` and in the root `cmdline.txt`. `[pause]`

Except there's a catch: `config.txt` sets `os_prefix=current/`. So the Pi firmware reads `current/cmdline.txt`, and the root `cmdline.txt` never even reaches the kernel.

---

## 2:30 — Real first-boot surprises

_(On screen: `01-first-boot.log` and `02-baseline.log`)_

My first boot did not go perfectly — and I want to show you what actually happened. `[pause]`

Surprise number one: Wi-Fi didn't come up. `wlan0` was down, even though cloud-init had already written the netplan config. Because `optional: true` was set, Ubuntu didn't wait and didn't retry. Running `netplan --debug apply` brought it right up. `[pause]`

And just a quick hygiene note: debug output printed my Wi-Fi password into the raw serial log, so I wrote a small Python script — `sanitize-log.py` — to strip terminal noise and redact secrets before anything touches Git. `[pause]`

Surprise number two: while I was still checking the package version, `unattended-upgrades` grabbed the apt lock and upgraded the kernel from `7.0.0-1017` to `7.0.0-1024`. `[pause]`

_(On screen: highlight `reboot: Restarting system with command '1 tryboot'` in `02-baseline.log`)_

And surprise number three: switching to the new kernel took two reboots. On the first reboot, it came back into `1017`. Then `piboot-try-reboot.service` issued a `tryboot` command seventeen seconds later, and booted `7.0.0-1024`.

---

## 3:30 — The baseline

_(On screen: `uname -a`, `/proc/cmdline`, `CONFIG_GDB_SCRIPTS=y`)_

So this is my real baseline. `[pause]`

Ubuntu 26.04.1 LTS on a Raspberry Pi 4. Kernel `7.0.0-1024-raspi`, package version `7.0.0-1024.24`. `[pause]`

The serial console is `ttyS0`, the mini-UART — Bluetooth still owns `ttyAMA0`. Boot is firmware-direct, no U-Boot. And `CONFIG_GDB_SCRIPTS` is enabled, which will help us later if we need live debugging. `[pause]`

That exact release string — `7.0.0-1024-raspi` — is what I have to reproduce.

---

## 4:20 — Why build inside a container

_(On screen: `containers/ubuntu-kernel.Dockerfile` and `scripts/build.sh`)_

My laptop runs Arch Linux, not Ubuntu. `[pause]`

If I installed Ubuntu packaging tools straight onto Arch, versions would drift, and I'd spend hours chasing build errors that have nothing to do with the kernel. `[pause]`

So I built a small Ubuntu 26.04 container with Podman. Inside it, I install the kernel build dependencies, the ARM64 cross-compiler, `ccache`, and `fakeroot`. `[pause]`

One snag I hit right away: `apt-get build-dep linux-raspi` failed on my x86_64 host, because `linux-raspi` is an arm64-only package. Switching that line to `apt-get build-dep linux` solved it cleanly.

---

## 5:45 — Building `7.0.0-1024.24`

_(On screen: `git log` in `work/resolute`, `scripts/build.sh` walkthrough, timelapse of build)_

Next, I made sure my kernel source tree matched the Pi. `[pause]`

A plain `git clone` of Launchpad's `linux-raspi` repo gave me an old 5.15 `master` branch, so I pulled the exact tag matching my board: `Ubuntu-raspi-7.0.0-1024.24`. `[pause]`

In `scripts/build.sh`, I mount the `work/` directory and a `ccache` folder into the container, set the architecture to `arm64`, and run `debian/rules binary-raspi`. `[pause]`

Targeting `binary-raspi` skips the `raspi-realtime` flavor we don't need right now. And passing `do_tools=false` and `do_skip_checks=true` skips userspace tools and buildd checks during fast iteration. For a real SRU submission later, I'll turn those checks back on. `[pause]`

_(On screen: `ls -lh work/_.deb`and`dpkg-deb -I`)\*

After the build finishes, four `.deb` packages land right in `work/`: image, modules, headers, and buildinfo. All `arm64`, all version `7.0.0-1024.24`.

---

## 7:15 — Installing with `piboot-try`

_(On screen: `scp`, `dpkg -i`, `picocom` serial boot)_

Now it's time to actually boot it. `[pause]`

Before touching the Pi, I start `picocom` on the host so the entire reboot is captured from the first line. `[pause]`

Over SSH, I copy the image and modules packages to the Pi, install them with `dpkg -i`, and reboot. `[pause]`

This is where `piboot-try` really shines. It puts my new kernel, initramfs, and device tree files into `/boot/firmware/current/`, and keeps the untouched stock December 1 kernel safely in `/boot/firmware/old/`.

---

## 8:30 — The payoff

_(On screen: stock `uname -a` above rebuilt `uname -a`, full screen)_

And there it is. `[pause]`

Stock baseline: `7.0.0-1024-raspi`, `#24-Ubuntu`, built November 10th on Canonical's build server. `[pause]`

My rebuild: `7.0.0-1024-raspi`, `#24`, built December 16th inside my Ubuntu container, booting cleanly over one wire. `[pause]`

Same release. Same ABI. My own build.

---

## 9:15 — What's next (Episode 2)

_(On screen: `dmesg` lines for `brcmfmac` and `numa`, then `CONFIG_KASAN`)_

Now that the build, install, and serial-boot loop works end to end, I can stop setting up and start hunting. `[pause]`

Even on boot one, `dmesg` already gave me a couple of leads: `brcmfmac` complaining about the country setting and channel errors, and the firmware passing a `numa` option the kernel rejects on every boot. `[pause]`

In episode two, I'm moving `work/resolute` onto `master-next`, turning on `KASAN` and `lockdep`, and checking open Launchpad bugs — to find a real defect we can reproduce and fix.

---

## 9:55 — End card

_(On screen: GitHub repo link + Episode 2 card)_

All the baseline logs, scripts, and writeups are in the GitHub repo linked below. `[pause]`

Thanks for watching — I'll see you in episode two.

---

## Pronunciation guide (for practice)

| Written             | How to say it                                                      |
| ------------------- | ------------------------------------------------------------------ |
| `7.0.0-1024-raspi`  | _"seven dot zero dot zero, dash ten twenty-four, raspi"_           |
| `7.0.0-1024.24`     | _"seven dot zero dot zero, dash ten twenty-four, dot twenty-four"_ |
| `aarch64` / `arm64` | _"A-arch sixty-four"_ / _"arm sixty-four"_                         |
| `ABI`               | _"A-B-I"_                                                          |
| `brcmfmac`          | _"B-R-C-M F-mac"_                                                  |
| `ccache`            | _"C-cache"_                                                        |
| `.deb`              | _"dot deb"_                                                        |
| `dpkg`              | _"D-package"_ (or _"D-P-K-G"_)                                     |
| `FT232H`            | _"F-T two-three-two H"_                                            |
| `GPIO`              | _"G-P-I-O"_                                                        |
| `initramfs`         | _"in-it-ram-F-S"_                                                  |
| `KASAN`             | _"KAY-san"_                                                        |
| `lockdep`           | _"LOCK-dep"_                                                       |
| `netplan`           | _"NET-plan"_                                                       |
| `numa`              | _"NOO-ma"_                                                         |
| `os_prefix`         | _"O-S prefix"_                                                     |
| `piboot-try`        | _"pi-boot try"_                                                    |
| `picocom`           | _"PIE-co-com"_                                                     |
| `SRU`               | _"S-R-U"_                                                          |
| `ttyAMA0`           | _"T-T-Y A-M-A zero"_                                               |
| `ttyS0`             | _"T-T-Y S zero"_                                                   |
| `ufw`               | _"U-F-W"_                                                          |
| `uname -a`          | _"you-name dash A"_                                                |
| `wlan0`             | _"W-lan zero"_                                                     |
| `x86_64`            | _"x-eighty-six sixty-four"_                                        |
