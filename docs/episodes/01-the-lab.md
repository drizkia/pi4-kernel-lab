# Episode 1 — The lab

**Runtime target:** 8:20 · **Status:** footage in progress · **Deliverable:** `docs/00-baseline.md`

> Logline: *Before I can rebuild Ubuntu's kernel, I need a lab where I can see a machine fail.
> This is the Pi, the wire, and the baseline everything else is measured against.*

The episode has one job: **establish a trustworthy baseline**. Not "here is my setup" — that's a
vlog. The claim is "I have a known-good state, captured from the first byte, and episode 2 has to
reproduce it."

---

## Footage audit

What is usually already recorded by this point, and what it's worth:

| Footage | In the edit | Note |
|---|---|---|
| `pacman` install | 3 s timelapse | never show real time |
| `git clone` | 3 s timelapse | same |
| Wiring close-ups | 40–60 s | keep, this is the teaching shot |
| Hardware pan | 30 s | needs a clean background and steady hands |
| **Seed files on the card** | **20 s** | **have it — `network-config`, `meta-data`, `cmdline.txt`** |
| **Hotspot + phone control test** | **25 s** | **have it — phone fails, firewall fixed, phone works** |
| **First serial boot** | **60–90 s** | **missing — this is the episode** |
| **`uname -a` on the Pi** | **15 s** | **missing — the payoff** |
| **Baseline commands** | **60 s** | **missing** |
| **Recovery card ritual** | 15 s | **missing — cheapest credibility in the episode** |
| **Promise to camera** | 20 s | **missing — sets up ep 2** |

If the boot log isn't captured yet, stop and get it. Everything else is replaceable.

---

## Timed skeleton

Key lines are beats, not final script. Write the real VO from the captured log afterwards.

| Time | Beat | On screen | Say (beat) |
|---|---|---|---|
| 0:00 | Cold open | serial log scrolling, no intro | "This is a Raspberry Pi 4 booting Ubuntu. By episode eight, I'll have sent a patch to the team that builds this kernel — and you'll see exactly what they said about it." |
| 0:25 | Title + promise | title card | "Eight episodes. Rebuild the kernel, break it, debug it over one wire, submit a fix." |
| 0:45 | Why this board | Pi on desk | "Pi 4: cheap, arm64, and Canonical certifies Ubuntu on it. When it dies, it dies visibly." |
| 1:15 | The real deliverable | graphic: 8 boxes → one patch | "The deliverable isn't the video. It's a patch in Canonical's review queue, with a Launchpad bug and a test case." |
| 1:45 | Lab tour | pan: Pi, PSU, FT232H, 2 cards, button | "Two SD cards. This one is the recovery card — it never gets touched again." |
| 2:25 | Why UART | wiring close-up | "When the kernel dies before the network exists, serial is the only witness." |
| 3:05 | Wiring | diagram overlay + hands | "Ground first. TX to RX, RX to TX. Three point three volts only — never the five-volt pin." |
| 3:45 | Reset button | button on RUN pads | "A button across RUN resets the SoC without cutting power. Kinder to the card than yanking USB-C." |
| 4:05 | Trusting the path | seed files, then phone on the hotspot | "Before I trust the Pi, I need to trust the way back to it. No cable to the router — so the laptop is the access point." |
| 4:17 | The receipt | `meta-data` instance-id vs `cmdline.txt` | "Same instance ID in both. That's the receipt that the seed actually took." |
| 4:27 | The control | phone joins, fails, `ufw status verbose` | "Phone won't route. NAT was fine — the forward policy was dropping it." |
| 4:40 | Phone works | one rule, phone loads a page | "Phone works. So the path is good, and the Pi is the only thing left untested." |
| 4:55 | First boot | split: hand on power + log | "Nothing yet. The firmware doesn't talk on this wire unless you ask it to." |
| 5:30 | First kernel line | log | "There it is. That's the kernel, before userspace, before the network." |
| 5:55 | Login + `uname -a` | terminal | "That's the kernel I have to beat." |
| 6:25 | Baseline | 5 commands, one per beat | "Version, cmdline, boot path. Everything after this is measured against these three lines." |
| 7:15 | What's still unknown | `cat /proc/cmdline`, open question | "Two cmdline files on this card and I don't know yet which one the kernel actually sees. Episode three answers that." |
| 7:40 | The promise | camera | "Next episode: this exact kernel, built by me, on this laptop, for this board." |
| 8:00 | End card | repo + ep 2 teaser | "Logs and scripts in the repo. Link below." |
| 8:20 | Out | — | — |

**The four moments that must land.** If the edit is weak, it's because one of these got cut:

1. **The log arriving** (4:55–5:55) — hold the shot, let it scroll, no music.
2. **`uname -a`** (5:55) — full screen, readable font, beat of silence after.
3. **The recovery card** (1:45) — label it and put it away on camera. It's a promise of discipline.
4. **The phone** (4:27–4:40) — a device you already trust proves the path before you blame the Pi.
   This is the only moment in the episode that recurs in every later one; it is the method.

---

## Shot list

| # | Shot | Type | Len | Notes | Done |
|---|---|---|---|---|---|
| 1 | Serial log scrolling, full screen | screen | 20 s | 1080p60, large font, dark theme | [ ] |
| 2 | Hardware pan: Pi, PSU, FT232H, cards | camera | 30 s | steady, clean desk, no clutter | [ ] |
| 3 | Recovery card labelled and set aside | camera | 15 s | write "STOCK — DO NOT TOUCH" | [ ] |
| 4 | Wiring: 3 duponts, close-up | camera | 40 s | show pin numbers, not just colours | [ ] |
| 5 | Wiring diagram overlay | graphic | — | `assets/wiring.svg` | [ ] |
| 6 | Button across RUN, pressed once | camera | 15 s | show it's a tap, not a hold | [ ] |
| 7 | Boot partition: `network-config` open | screen | 10 s | SSID line readable, password blurred | [ ] |
| 8 | `meta-data` + `cmdline.txt` side by side | screen | 10 s | same instance ID, highlight it | [ ] |
| 9 | `nmcli connection up MyHotspot` | screen | 8 s | one line, typed | [ ] |
| 10 | Phone joins, fails, `ufw status verbose` | camera+screen | 12 s | phone screen readable | [ ] |
| 11 | One rule added, phone loads a page | screen | 8 s | real page load, no cuts | [ ] |
| 12 | Power-on + log start, split screen | camera+screen | 60 s | keep rolling even if silent | [ ] |
| 13 | Login over serial | screen | 20 s | type slowly, real typing | [ ] |
| 14 | `uname -a` | screen | 15 s | full screen, no overlay covering it | [ ] |
| 15 | Baseline commands | screen | 60 s | 5 commands only | [ ] |
| 16 | `cat /proc/cmdline` + open question | screen | 20 s | sets up ep 3 | [ ] |
| 17 | Talking head: the promise | camera | 20 s | eye contact, no script reading | [ ] |
| 18 | `pacman` / `clone` timelapse | screen | 3 s | speed up 20× | [ ] |

---

## On-camera commands (exactly these, nothing more)

This is the **on-camera subset**. The full procedure — the upgrade, the artefact copy, the journal
capture — lives in [`docs/00-baseline.md`](../00-baseline.md). Do not invent a third list.

**On the host, card mounted** (three commands, 20 s — this is the "did the seed take" proof).
`BOOT` is wherever the card's boot partition is mounted, e.g. `/mnt/sdboot`:

```bash
cat "$BOOT/network-config"
grep ^instance-id "$BOOT/meta-data"
cat "$BOOT/cmdline.txt"
```

**On the Pi, network check** (before the baseline; `nmcli` calls `wlan0` unmanaged on this image —
netplan drives systemd-networkd):

```bash
networkctl status wlan0
ping -c3 1.1.1.1
```

**On the Pi, baseline** (five commands — nothing else):

```bash
uname -a
cat /proc/cmdline
dpkg -s linux-image-raspi | grep ^Version
rpi-eeprom-update
ls -la /boot/firmware
```

Everything else (`df`, `free`, full `dpkg -l`, config copy) happens off-camera and lands in
`docs/00-baseline.md`.

---

## If the Pi won't associate

The phone already proved the AP works, so this is now a Pi-side problem. Cheapest check first.

1. **Did the seed apply at all?** The proof is a NetworkManager profile, not a file. If you can't log
   in yet, mount the card and confirm `network-config` exists and the SSID matches the AP
   **character for character** — case and trailing whitespace included. A typo here is silent.
2. **Check `hidden` in the seed after every flash.** The Imager wrote `hidden: true` on this card
   even though the AP advertises its SSID (`nmcli -f 802-11-wireless.hidden connection show
   MyHotspot` → `no`). A hidden flag makes the client send directed probe requests instead of using
   scan results — a known source of slow or failed association on `brcmfmac`. It is removed from
   this card; check it again if you re-flash.
3. **`optional: true` means the boot does not wait for the network.** "It booted" is not evidence
   that WiFi worked — it is evidence that it didn't hang. On this card the first boot had `wlan0`
   **DOWN** even though cloud-init had written `/etc/netplan/50-cloud-init.yaml`; `sudo netplan apply`
   brought it up, and every reboot since autoconnects. Check `networkctl status wlan0` — `nmcli`
   reports the interface as unmanaged.
4. **Band and channel.** The AP must be on 2.4 GHz ch 1–13 under `regdomain=ID`. A Pi 4 can do
   5 GHz, but desk-distance range is worse and a DFS channel can take 60 s to associate — which
   looks exactly like a failure.
5. **WPA2-PSK only.** `key-mgmt: wpa-psk` is correct. WPA3/SAE on `brcmfmac` presents as a
   wrong-password loop, which sends you hunting for a typo that isn't there.
6. **Then the radio.** `dmesg | grep -i brcmfmac` — firmware load first, then
   `deauthenticating ... reason=`. Reason 2 or 15 is usually credentials, 3 is the AP leaving,
   4 is inactivity.

## If the host AP won't route

Run the ladder from the *phone*, not the Pi. Each rung rules out everything below it.

1. `ip -br a` → did the client get a `10.42.0.x` address?
2. `ping 10.42.0.1` → `dnsmasq` and the AP are alive.
3. `ping 1.1.1.1` → forwarding and NAT.
4. `getent hosts archive.ubuntu.com` → DNS only.
5. `sysctl net.ipv4.ip_forward` → must be `1` **while the AP is up**. NetworkManager flips it on
   activation and back on deactivation, so reading `0` with the AP down proves nothing.
6. `ufw status verbose` / `nft list ruleset` → `DEFAULT_FORWARD_POLICY="DROP"` is the usual
   culprit. NAT was never the problem.
7. Fix with a route rule, never by disabling the firewall:
   `ufw route allow in on wlan0 out on wlp98s0`.

---

## If the first boot fails

Keep recording. The troubleshooting is better content than a clean boot, and it's honest.

The image ships serial console enabled — `current/cmdline.txt` contains
`console=serial0,115200`. So if the wire is silent, suspect the wire, not the config.

Check in this order, narrating as you go:

1. `/dev/ttyUSB0` exists? `dmesg | tail`, `lsusb` (expect `0403:6014`).
2. TX/RX swapped, or no common ground.
3. Baud — 115200, then 9600.
4. `enable_uart=1` present in `config.txt`? (It is, by default.)
5. EEPROM older than 2022-11-25 → nothing on serial *and* nothing on HDMI.
6. `serial0` is the mini-UART (`ttyS0`) on a Pi 4 unless Bluetooth is disabled. If you add
   `dtoverlay=disable-bt`, the console moves to `ttyAMA0` — don't change both at once.

Do not cut the failed attempt out of the episode. Cut the five minutes of you staring at it.

---

## Appendix — what the card actually contains

Read from the boot partition of the flashed card. Redacted copies live in
`docs/baseline/pre-boot/`, with the password and the hash replaced by `<redacted>`. Never commit
the card's originals — this repo is public.

`network-config` (netplan → NetworkManager):

```yaml
network:
  version: 2
  ethernets:
    eth0:
      dhcp4: true
      dhcp6: true
      optional: true
  wifis:
    wlan0:
      dhcp4: true
      regulatory-domain: "ID"
      access-points:
        "cyberlegion":
          password: "<redacted>"
      optional: true
```

`meta-data`:

```yaml
instance-id: rpi-imager-<timestamp>
```

Root `cmdline.txt`:

```
 cfg80211.ieee80211_regdom=ID ds=nocloud;i=rpi-imager-<timestamp>
```

The two instance IDs match. **That is the receipt that the seed was applied** — show it, it is the
cheapest proof in the episode.

**But note the trap.** `config.txt` sets `os_prefix=current/`, so the firmware reads
`current/cmdline.txt`, not the root one:

```
console=serial0,115200 multipath=off dwc_otg.lpm_enable=0 console=tty1 root=LABEL=writable \
  rootfstype=ext4 panic=10 rootwait fixrtc
```

No `ds=` in it. The seed is still found because it sits on the boot partition, so the `ds=` hint is
probably inert — but "probably" is the point. `cat /proc/cmdline` on the Pi settles it, and that is a
better episode-3 hook than "I don't know how it boots".

---

## Graphics needed

- `assets/wiring.svg` — Pi 40-pin header, 3 wires, FT232H, RUN button.
- `assets/series-map.svg` — 8 episodes, arrow ending at "one patch through review".
- `assets/seed-chain.svg` — boot partition → cloud-init → NetworkManager, three boxes.
- Lower third: `uname -r` string, monospace.

---

## Publish

**Title options**

1. I'm rebuilding Ubuntu's kernel for a Raspberry Pi 4 (and getting a patch through review)
2. The kernel lab: one Pi, one wire, eight episodes
3. Rebuilding Ubuntu's kernel — Ep. 1: the lab

**Thumbnail:** Pi 4 with three dupont wires, big `EP 1`, a strip of serial log, no face needed.

**Description**

```
Episode 1 of 8. I'm rebuilding Ubuntu 26.04's kernel for a Raspberry Pi 4,
debugging it over a single UART wire, and working toward one patch through
review in Canonical's kernel tree.

00:00 The machine that has to fail
00:45 Why a Pi 4
01:15 What "done" means
01:45 The lab
02:25 Why UART
03:05 Wiring
03:45 Reset without unplugging
04:05 Trusting the path to it
04:55 First boot
05:30 The kernel I have to beat
06:25 Baseline
07:15 What I still don't know
07:40 Next episode

Plan, scripts, logs: <repo>
```

**Pinned comment:** the exact host-side commands, since they date badly and most viewers won't be on
Arch with `ufw`. The method is in the video; the plumbing goes here.

---

## Pre-publish checklist

- [ ] Boot log captured to `docs/logs/`, first line included
- [ ] `docs/00-baseline.md` filled in — no `TBD` left
- [ ] `cat /proc/cmdline` from the Pi compared against `current/cmdline.txt`
- [ ] Seed files captured for the record with password and hash **redacted**
- [ ] `network-config` SSID matches the AP exactly; no `hidden:` flag
- [ ] Phone control test recorded: fail → fix → pass, in one unbroken take
- [ ] Episode 2 is at least 80% filmed (don't publish a promise you can't keep)
- [ ] Repo pushed, README status updated
- [ ] Chapters in description match the actual edit
- [ ] Captions reviewed for the command names (`ttyAMA0`, `linux-raspi`, `rpi-eeprom-update`)
- [ ] Audio levelled to −14 LUFS, no clipping on the button click
