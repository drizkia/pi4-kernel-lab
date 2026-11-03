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
| 0:00 | Cold open | serial log scrolling, no intro | "This is a Raspberry Pi 4 booting Ubuntu. By episode eight, one of my patches will be in this kernel." |
| 0:25 | Title + promise | title card | "Eight episodes. Rebuild the kernel, break it, debug it over one wire, ship a fix." |
| 0:45 | Why this board | Pi on desk | "Pi 4: cheap, arm64, and Canonical certifies Ubuntu on it. When it dies, it dies visibly." |
| 1:15 | The real deliverable | graphic: 8 boxes → one commit | "The deliverable isn't the video. It's a commit in Canonical's tree, with a Launchpad bug and a test case." |
| 1:45 | Lab tour | pan: Pi, PSU, FT232H, 2 cards, button | "Two SD cards. This one is the recovery card — it never gets touched again." |
| 2:30 | Why UART | wiring close-up | "When the kernel dies before the network exists, serial is the only witness." |
| 3:15 | Wiring | diagram overlay + hands | "Ground first. TX to RX, RX to TX. Three point three volts only — never the five-volt pin." |
| 3:50 | Reset button | button on RUN pads | "A button across RUN resets the SoC without cutting power. Kinder to the card than yanking USB-C." |
| 4:10 | First boot | split: hand on power + log | "Nothing yet. The firmware doesn't talk on this wire unless you ask it to." |
| 4:30 | First kernel line | log | "There it is. That's the kernel, before userspace, before the network." |
| 5:00 | Login + `uname -a` | terminal | "That's the kernel I have to beat." |
| 5:30 | Baseline | 5 commands, one per beat | "Version, cmdline, boot path. Everything after this is measured against these three lines." |
| 6:45 | What's still unknown | `ls /boot/firmware`, DTB question | "I don't know yet whether the firmware loads this kernel directly or hands off to a bootloader. Episode three answers that." |
| 7:20 | The promise | camera | "Next episode: this exact kernel, built by me, on this laptop, for this board." |
| 7:50 | End card | repo + ep 2 teaser | "Logs and scripts in the repo. Link below." |
| 8:20 | Out | — | — |

**The three moments that must land.** If the edit is weak, it's because one of these got cut:

1. **The log arriving** (4:10–5:00) — hold the shot, let it scroll, no music.
2. **`uname -a`** (5:00) — full screen, readable font, beat of silence after.
3. **The recovery card** (1:45) — label it and put it away on camera. It's a promise of discipline.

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
| 7 | Power-on + log start, split screen | camera+screen | 60 s | keep rolling even if silent | [ ] |
| 8 | Login over serial | screen | 20 s | type slowly, real typing | [ ] |
| 9 | `uname -a` | screen | 15 s | full screen, no overlay covering it | [ ] |
| 10 | Baseline commands | screen | 60 s | 5 commands only | [ ] |
| 11 | `ls /boot/firmware` + open question | screen | 20 s | sets up ep 3 | [ ] |
| 12 | Talking head: the promise | camera | 20 s | eye contact, no script reading | [ ] |
| 13 | `pacman` / `clone` timelapse | screen | 3 s | speed up 20× | [ ] |

---

## On-camera commands (exactly these, nothing more)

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

## If the first boot fails

Keep recording. The troubleshooting is better content than a clean boot, and it's honest.

Check in this order, narrating as you go:

1. `/dev/ttyUSB0` exists? `dmesg | tail`, `lsusb` (expect `0403:6014`).
2. TX/RX swapped, or no common ground.
3. Baud — 115200, then 9600.
4. `enable_uart=1` present in `config.txt`?
5. EEPROM older than 2022-11-25 → nothing on serial *and* nothing on HDMI.

Do not cut the failed attempt out of the episode. Cut the five minutes of you staring at it.

---

## Graphics needed

- `assets/wiring.svg` — Pi 40-pin header, 3 wires, FT232H, RUN button.
- `assets/series-map.svg` — 8 episodes, arrow ending at "one merged patch".
- Lower third: `uname -r` string, monospace.

---

## Publish

**Title options**

1. I'm rebuilding Ubuntu's kernel for a Raspberry Pi 4 (and getting a patch merged)
2. The kernel lab: one Pi, one wire, eight episodes
3. Rebuilding Ubuntu's kernel — Ep. 1: the lab

**Thumbnail:** Pi 4 with three dupont wires, big `EP 1`, a strip of serial log, no face needed.

**Description**

```
Episode 1 of 8. I'm rebuilding Ubuntu 26.04's kernel for a Raspberry Pi 4,
debugging it over a single UART wire, and working toward one patch merged
into Canonical's kernel tree.

00:00 The machine that has to fail
00:45 Why a Pi 4
01:15 What "done" means
01:45 The lab
02:30 Why UART
03:15 Wiring
03:50 Reset without unplugging
04:10 First boot
05:00 The kernel I have to beat
05:30 Baseline
06:45 What I still don't know
07:20 Next episode

Plan, scripts, logs: <repo>
```

---

## Pre-publish checklist

- [ ] Boot log captured to `docs/logs/`, first line included
- [ ] `docs/00-baseline.md` filled in — no `TBD` left
- [ ] Episode 2 is at least 80% filmed (don't publish a promise you can't keep)
- [ ] Repo pushed, README status updated
- [ ] Chapters in description match the actual edit
- [ ] Captions reviewed for the command names (`ttyAMA0`, `linux-raspi`, `rpi-eeprom-update`)
- [ ] Audio levelled to −14 LUFS, no clipping on the button click
