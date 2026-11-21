# Pi 4 Kernel Lab — 12-week plan

**North star:** produce **one patch submitted to the Ubuntu kernel team and carried through review** —
merged if they take it, and the review thread either way. Everything else — the videos, the build
scripts, the UART rig — exists to make that patch credible and to make you the obvious candidate.

- Host: ASUS M5406WA, Omarchy (Arch), Zen 5, 12C/24T
- Target: Raspberry Pi 4B, Ubuntu 26.04 LTS "Resolute Raccoon", kernel **7.0.0-10xx-raspi**
- Console: FT232H (default UART mode) on GPIO14/15
- Signature project: **SRU backport into `linux-raspi` / `linux` for resolute**
- Output: 8 episodes, 8 writeups, 1 repo, 1 Launchpad bug, 1 patch on the kernel-team list

---

## 0. Definition of done

Two tiers, because only one of them is under your control.

**You control these — ship all of them or the portfolio is not finished:**

- [ ] A Launchpad bug with a complete **SRU template** for a real, user-visible Pi 4 defect.
- [ ] A patch **submitted to `kernel-team@lists.ubuntu.com`** in the exact stable-patch format.
- [ ] Before/after evidence captured over UART: same reproducer, same board, `uname -a` in the log.
- [ ] 8 published episodes + 8 written posts, each linking a commit, a log, and a diff.
- [ ] `README.md` a hiring manager can skim in 90 seconds: the bug, the patch, the thread.

**The team controls these — aim for them, never promise them:**

- [ ] One, then two `Acked-by` from Canonical engineers.
- [ ] The patch landing in `master-next` (ships in the next upload).
- [ ] Merged and present in a released `linux-raspi` update.

A rejected patch with a public, technical review thread still satisfies every box in the first tier.
That is the honest bar: **submitted and reviewed**, not **merged**.

Stretch: a second patch (different subsystem), or the same fix carried to noble's HWE 7.0 kernel.

---

## 1. Why this shape

- "How to compile the Ubuntu kernel" is a solved, 200-video topic. It proves you can follow a wiki.
- "I found a bug Canonical hadn't fixed, reproduced it on hardware, wrote the SRU justification,
  survived review, and got it merged" is the job description. Nobody else's portfolio has it.
- The backport is the _only_ deliverable that survives after the channel dies. Optimise for it.
- AdSense is not a financial plan at this scale (see §11). The channel is a lead generator for the job.

Rule for every episode: **the failure is the content.** Never stage one. Real dead ends, real
misreads of a stack trace, real review comments. Engineers can smell a fake within 30 seconds.

---

## 2. Lab

### Bill of materials

| Item                                              | Notes                                                                          |
| ------------------------------------------------- | ------------------------------------------------------------------------------ |
| Pi 4B (2/4/8 GB)                                  | 4 GB+ if you ever want the desktop image; server image is better here          |
| Official 5V/3A USB-C PSU                          | do not power from the laptop or a hub                                          |
| 2 × microSD (16 GB+)                              | one **stock, untouched** recovery card; one lab card                           |
| FT232H breakout                                   | must expose 3.3V I/O; check for a VCCIO jumper and set it to 3.3V              |
| 4 × dupont wires                                  | short, and label them                                                          |
| USB HID relay (~$8) **or** optocoupler + resistor | across the Pi's **RUN** pads for scripted reset                                |
| Case/fan                                          | the Pi will run for hours during builds; thermal throttling ruins timing tests |

Optional but genuinely useful: USB SSD boot (faster `dpkg -i`, fewer SD card deaths).

### Wiring (3.3V logic only — never RS-232 levels)

| Pi 4 40-pin | Signal        | FT232H                    |
| ----------- | ------------- | ------------------------- |
| pin 6       | GND           | GND                       |
| pin 8       | GPIO14 / TXD  | RXD                       |
| pin 10      | GPIO15 / RXD  | TXD                       |
| —           | 3V3 reference | VCCIO (3.3V), **not** VCC |

Cross TX↔RX. Common ground is mandatory. 115200 8N1, no flow control.

### Reset, not power-cycle

Wire the relay across the **RUN** pads (active-low reset). Power-cycling a Pi 4 through a hub is
unreliable; RUN is instant and leaves the SD card alone. This is what makes the automated loop work.

### FT232H gotcha

The FT232H defaults to **asynchronous UART mode**, with or without an EEPROM, so it should appear
as `/dev/ttyUSB0` immediately. If it doesn't: `dmesg | tail`, `lsusb` (expect `0403:6014`), and if the
breakout's EEPROM was programmed for MPSSE/FIFO, reprogram it with FT_PROG. Note that one FT232H
channel cannot do UART **and** MPSSE GPIO at the same time — if you later want JTAG plus console,
that's an FT2232H (channel A = UART, channel B = MPSSE).

### OS choice: server image

`ubuntu-26.04-preinstalled-server-arm64+raspi.img.xz`.

For kernel work the image is just a harness around the kernel — and the kernel is the _same_
`linux-image-raspi` package either way. So pick the harness with the least between you and the kernel:

- **Loop time.** Server reaches a login prompt in ~10 s; GNOME on a Pi 4 takes 30 s+ before you can
  even see a prompt. Your inner loop is reset → capture → grep, so this compounds across a bisect.
- **Log signal.** No gdm, no gnome-shell, no trackers, no snapd churn. The oops is not buried in 400
  lines of userspace noise, which also makes it readable on camera.
- **No plymouth, no DRM confounders.** `splash` and the graphical VT can swallow or garble serial
  output, and a desktop hang makes you ask "did my kernel hang, or did the compositor?" You want that
  question to have exactly one answer.
- **Headless first boot.** The server image runs cloud-init, which is a feature here: pre-seed
  `user-data`/`network-config` on the FAT boot partition and the Pi comes up with your user, SSH key,
  and no monitor or keyboard ever attached. The desktop image wants an interactive setup wizard.
- **SRU test case.** "Flash server image, `dpkg -i`, run `verify.sh`" is five reproducible lines a
  reviewer can follow on their own Pi. "Boot to GNOME and click around" is not.
- **SD wear and thermal.** Less writes, less idle CPU, no compositor keeping the SoC warm — fewer
  dead cards and less throttling noise in timing-sensitive tests.

Switch to desktop only for an episode that is _about_ vc4/DRM or a desktop-session bug. Since the
kernel package is identical, that is an `apt install ubuntu-desktop` away, not a reflash.

Check the boot EEPROM date first — 26.04 on a Pi 4 needs **≥ 2022-11-25**:

```bash
rpi-eeprom-update
```

#### 26.04 LTS, not 26.10

Use **26.04 "Resolute Raccoon"** (kernel 7.0.0-10xx-raspi), not 26.10 "Stonking Stingray" (7.3).

- **SRU is an LTS activity.** 26.10 is days old, lives 9 months (EOL July 2027), and has a sliver of
  the user base. A fix there affects almost nobody; the same fix on 26.04 affects Pi 4 users for five
  years. Reviewer priority follows users.
- **Candidate supply.** 7.3 already contains most of what you would backport. The unfixed bugs live in
  the older base. Hunting in a three-releases-newer tree means hunting in a mostly-clean tree.
- **Settled base.** 26.04 has had six months of updates; the Pi image is boring. 26.10 is a week old —
  you would spend the first fortnight debugging the distro, and distro papercuts are noise in a
  kernel portfolio.
- **Artifact longevity.** A README pointing at 26.10 rots in July 2027. 26.04 is supported to 2031, so
  the LP bug, the tree, and the reproduction steps stay valid for the whole job hunt.
- **Certification.** Canonical certifies LTS only. Pi 4B is certified on 26.04; 26.10 has a raspi
  flavour but will never be certified. If the story is "Ubuntu on Pi 4", use the release Canonical
  stands behind on that board.
- **Vocabulary.** LTS lifecycle, HWE at 26.04.2, ESM — that is the team's native language.

Counterpoint, for honesty: 26.10 is the newest kernel and the team is uploading there right now, so it
is the shorter path if the goal were "get something into the current devel series fast." It is the
worse _portfolio_ base and the worse _SRU_ story.

Stretch goal after the first merge: carry the same fix to stonking as `[SRU][R/S]`. Multi-series SRU
targeting is exactly what the team does, and it is a better flex than starting on 26.10.

---

## 3. Host setup (Omarchy / Arch)

Two environments, deliberately separated. The host gets only what touches hardware, git, and
inspection. Everything the kernel build needs lives in the container.

### 3.1 Host packages — small on purpose

```bash
sudo pacman -S --needed git podman picocom python-pyserial gdb ccache dpkg dtc
sudo usermod -aG uucp "$USER"                                                # /dev/ttyUSB0
sudo usermod --add-subuids 100000-165535 --add-subgids 100000-165535 "$USER" # rootless podman
```

Log out and back in. If rootless podman still complains, run `podman system migrate`.

That is the entire host list.

- `gdb` — Arch builds it with `--enable-targets=all`, so the stock binary already speaks aarch64.
  There is no `gdb-multiarch` package on Arch (that split is Debian/Ubuntu's). Verify with
  `gdb --configuration | grep enable-targets`. `aarch64-linux-gnu-gdb` exists in `extra` (17.2) but is
  a cross _userspace_ debugger: older than stock gdb and redundant for kernel work.
- `dpkg` on the host is for `dpkg-deb -c` and `dpkg -x` on built packages. Never `dpkg -i` into
  Arch's `/` — that is the one genuinely unsafe thing.
- `dtc` is for `dtc -I dtb -O dts` when a device-tree question comes up.
- `ccache` on the host is only for `ccache -s` inspection; the cache itself is mounted into the container.

**Deliberately not installed on the host:** `debhelper`, `fakeroot`, `aarch64-linux-gnu-gcc`,
`bc`, `flex`, `bison`, `libelf`, `pahole`, `cpio`, `zstd`, `kmod`, `rsync`. They are AUR packages or
version-drifting duplicates, and every one of them is a way for the build to fail for reasons that are
not your patch.

What the container cannot do, and therefore stays on the host: UART capture, relay reset, SD flashing,
`gdb` talking to `/dev/ttyUSB0`, and `bootlab`.

### 3.2 Build container

`containers/ubuntu-kernel.Dockerfile`:

```dockerfile
FROM ubuntu:26.04
ENV DEBIAN_FRONTEND=noninteractive
RUN sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/ubuntu.sources \
 && apt-get update \
 && apt-get build-dep -y linux-raspi \
 && apt-get install -y --no-install-recommends gcc-aarch64-linux-gnu ccache \
 && rm -rf /var/lib/apt/lists/*
```

```bash
podman build -t ubuntu-kernel-2604 containers/
```

`scripts/build.sh`:

```bash
#!/usr/bin/env bash
set -euo pipefail
TREE="${1:-$PWD/work/linux-raspi}"
podman run --rm -it \
  -v "$TREE:/src" \
  -v "$HOME/.cache/ccache-kernel:/ccache" \
  -w /src ubuntu-kernel-2604 \
  bash -lc '
    export $(dpkg-architecture -aarm64)
    export CROSS_COMPILE=aarch64-linux-gnu-
    export PATH=/usr/lib/ccache:$PATH
    export CCACHE_DIR=/ccache
    export MAKEFLAGS="-j$(nproc)"
    export LANG=C
    fakeroot debian/rules clean
    debian/rules build
    fakeroot debian/rules binary
  '
```

The `.deb`s land in the parent directory. Expect 25–50 min cold, 5–10 min warm with ccache. Once it
works, pin the image digest in a comment so "it builds" stays true in six months.

If packaging aborts on ABI or module checks because you are not reproducing Canonical's exact build:

```bash
skipabi=true skipmodule=true fakeroot debian/rules binary
```

### Source tree

```bash
cd ~/Data/pi4-kernel-lab/work
git clone -b master-next \
  https://git.launchpad.net/~ubuntu-kernel/ubuntu/+source/linux-raspi/+git/resolute
```

The raspi packaging lives in `debian.raspi/` (config in `debian.raspi/config/annotations`,
changelog in `debian.raspi/changelog`, ABI in `debian.raspi/abi/`). The generic tree is
`lp:~ubuntu-kernel/ubuntu/+source/linux/+git/resolute`, branch `master-next`.

Full clones are multi-GB. `--depth=1` is fine for building; unshallow when you need provenance.

**Do not target `linux-unstable`.** Target **resolute** (stable, real users) — that is what SRU means.

---

## 4. Repo layout

```
~/Data/pi4-kernel-lab/          # the repo
├── PLAN.md                    # this document, the plan of record
├── README.md                  # 90-second pitch + episode table + patch links
├── docs/
│   ├── 00-baseline.md         # uname, dpkg, config, EEPROM, cmdline
│   ├── 01-build.md
│   ├── 02-boot-chain.md       # diagram + evidence
│   ├── 03-uart.md
│   ├── 04-crash.md
│   ├── 05-hang.md
│   ├── 06-kgdb.md
│   ├── 07-backport.md         # the signature writeup
│   ├── episodes/              # shot lists + scripts, one per episode
│   └── logs/                  # the 3–4 boot logs kept as evidence
├── bootlab/                   # the harness (see §5)
├── containers/                # ubuntu-kernel.Dockerfile
├── scripts/
│   ├── build.sh               # container + cross build + ccache
│   ├── install.sh             # dpkg -i + flash-kernel + reboot
│   ├── console.sh             # tio wrapper, timestamped logs
│   └── verify.sh              # before/after reproducer, writes a report
├── labs/
│   ├── 01-null-deref/
│   ├── 02-hang/
│   └── 03-kgdb/
├── patches/                   # the actual SRU series, as .patch files
├── assets/                    # wiring + series diagrams, thumbnails
├── work/                      # git-ignored: linux-raspi tree, .debs, ~20 GB
└── .github/workflows/ci.yml   # checkpatch + dt_binding_check + one-module build
```

`work/` holds the kernel tree and every build artefact. It is git-ignored because the tree carries
its own git history and the builds are large — never commit it, never `git add -A` from the root
without checking.

Every `docs/NN-*.md` follows the same shape: **symptom → hypothesis → instrument → finding → fix →
what I'd do differently.** That last heading is the one interviewers quote back at you.

---

## 5. `bootlab` — build this once, use it in every episode

The harness is the differentiator. It is also literally what kernel CI teams do.

```
bootlab/
├── bootlab.py     # reset → capture → wait for regex → verdict → save log
├── relay.py       # USB HID relay (or uhubctl / Shelly) driver
└── config.toml    # port, baud, reset method, timeout, success/fail patterns
```

Behaviour:

```bash
bootlab run --since HEAD                 # reset, capture, PASS if "login:" appears
bootlab run --expect "BUG: KASAN"        # negative test: PASS if the splat appears
bootlab bisect <good> <bad> --test ./scripts/verify.sh
```

Implementation sketch (~150 lines):

1. Open `/dev/ttyUSB0` with `pyserial` at 115200, discard stale bytes.
2. Pulse the relay on RUN for 200 ms.
3. Read until `--expect`/success regex, a failure regex, or timeout (default 120 s).
4. Write `logs/<utc>-<sha>.log`, print a one-line verdict, exit 0/1.

Then `install.sh` = `scp` the `.deb`s, `dpkg -i`, `flash-kernel`, `reboot`, and `bootlab run`.
One command, one verdict. Every later episode gets faster because of this.

---

## 6. Season 1 — 8 episodes

Cadence: two evenings to build + film, one to edit, publish every 10–14 days. 12–18 min each.
Always cold-open on the failure, then the plan, then the work, then the lesson.

| #   | Title                                           | Length | The moment that sells it                            |
| --- | ----------------------------------------------- | ------ | --------------------------------------------------- |
| 1   | The lab: a Pi 4, a UART cable, and a plan       | 8–10   | `uname -a` and "this is the kernel I have to beat"  |
| 2   | Reproducing Canonical's build byte-for-byte     | 15     | your ABI string in `uname -a` on the Pi             |
| 3   | What actually boots: EEPROM → firmware → kernel | 12     | `readelf` proving the firmware can't load `vmlinuz` |
| 4   | Seeing the first line of boot                   | 12     | serial log from the very first byte                 |
| 5   | Reading an arm64 oops without guessing          | 15     | PC/LR decoded to a source line                      |
| 6   | Debugging a boot that prints nothing            | 15     | `initcall_debug` narrowing 3000 calls to 1          |
| 7   | A live kernel: ftrace and kgdb over one wire    | 18     | breakpoint hit, backtrace on the laptop             |
| 8   | Getting a patch into Ubuntu (2 parts)           | 20–25  | a Canonical engineer reviewing your patch in public  |

### Episode detail

**Ep 1 — The lab.** Hardware pan, wiring, the recovery SD card, baseline capture:
`uname -a`, `cat /proc/cmdline`, `cat /proc/device-tree/model`, `dpkg -l 'linux-*' | grep ^ii`,
`rpi-eeprom-update`, `ls /boot/firmware`. State the goal out loud: one merged patch by week 12.
Deliverable: `docs/00-baseline.md`.

**Ep 2 — Reproduce the build.** Clone `linux-raspi` `master-next`, container, cross toolchain,
`debian/rules build` + `binary`, install, boot, prove the ABI. Cover the three failure modes
everyone hits: ABI check, module version mismatch, initramfs missing your modules.
Deliverable: `scripts/build.sh`, first boot log.

**Ep 3 — Boot chain.** EEPROM → firmware → `config.txt` → bootloader → kernel + initramfs + DTB.
Show `file`/`readelf -h` on `vmlinuz` (it's a compressed PE/EFI-stub image — the Pi firmware can't
execute it directly), then show _your_ image's actual path to the kernel. This is under-documented
and verifying it on camera is real value. Deliverable: `docs/02-boot-chain.md` + diagram.

**Ep 4 — UART.** Wiring table, 3.3V warning, `enable_uart=1`, `dtoverlay=disable-bt`,
`console=ttyAMA0` vs `ttyS0`, `earlycon`, and why Bluetooth steals the PL011. Verify with
`/proc/device-tree/aliases/serial0` rather than trusting a blog. Deliverable: `scripts/console.sh`.

**Ep 5 — Crash.** Deliberate NULL deref in a small module you load, oops over serial, then:
`scripts/decode_stacktrace.sh`, `gdb vmlinux`, `addr2line`, KASAN as the "make the
invisible visible" follow-up. Explain the arm64 register dump honestly, including what you don't know.
Deliverable: `labs/01-null-deref/`.

**Ep 6 — Hang.** Break the initramfs (drop a module) or ship a bad DT change. Then `initcall_debug`,
`ignore_loglevel`, `keep_bootcon`, `no_console_suspend`, and serial SysRq if your config has it.
Deliverable: `labs/02-hang/`.

**Ep 7 — ftrace + kgdb.** `trace-cmd`, `function_graph`, kprobe events, then
`kgdboc=ttyAMA0,115200 kgdbwait`, `gdb vmlinux`, `target remote /dev/ttyUSB0`,
breakpoints, `lx-dmesg`, `lx-ps`. Explain the console/kgdb contention on one port and how to sequence it.
Deliverable: `labs/03-kgdb/`.

**Ep 8 — The backport.** Two parts: (A) hunting the bug, filing the LP bug, writing the SRU
template; (B) the patch, the build, before/after over UART, `git send-email`, then the review thread.
If review is still open at publish time, publish anyway and do a follow-up episode.

**Ep 9 (optional) — What review taught me.** 8 min, after the acks land. Highest-credibility episode
you will make, because it's the one where a Canonical engineer talked to you in public.

---

## 7. Signature project — the Ubuntu backport

### 7.1 What "backport" means here

Not "I compiled a kernel with my patch." It means: an upstream fix that Ubuntu does **not** have yet,
carried into the Ubuntu tree in Canonical's exact format, justified with an SRU bug, verified on real
hardware, and offered to the team that owns the tree in the form they can accept.

Target: **`linux-raspi`, resolute (26.04), kernel 7.0.0-10xx-raspi.**
If the bug also affects generic arm64, target `linux` instead — more visible, same process.

**How likely is a merge, honestly?** For a newcomer submitting one small, correctly formatted
cherry-pick of an upstream fix that reproduces on the target hardware: roughly even odds. The variance
is not in kernel knowledge, it is in the bug you pick, whether the tree already carries the fix, and
reviewer availability. Budget two or three review iterations and 2–8 weeks of latency.

The failure modes are mundane, not humiliating: the bug doesn't reproduce on your board; the fix is
already queued in `master-next`; the reviewer wants the series split; the patch needs to go upstream
first; you hit a freeze window. None of these mean you were wrong to try.

This is why the deliverable is **submitted and reviewed**, not merged (§0). A thread where a
Canonical engineer argues with you about locking is a better artifact than a silent merge — and it is
the part you can guarantee by doing the work.

### 7.2 Hunting the patch (start in week 2, not week 6)

Hunting grounds, in order of ease:

1. **stable-queue** — `https://git.kernel.org/pub/scm/linux/kernel/git/stable/stable-queue.git`,
   look in `queue-7.0/` for fixes not yet in the Ubuntu tree.
2. **Mainline since the Ubuntu base** — `git log --oneline v7.0..v7.1 -- drivers/mmc/host
drivers/usb/dwc2 drivers/gpu/drm/vc4 drivers/net/ethernet/broadcom drivers/thermal`.
3. **Launchpad** — open bugs against `linux-raspi`: `https://bugs.launchpad.net/ubuntu/+source/linux-raspi`.
   A bug with a known upstream fix and no Ubuntu patch is the jackpot: the SRU justification is already written.
4. **Ubuntu CVE tracker** — `git clone https://git.launchpad.net/ubuntu-cve-tracker`, find a
   `linux-raspi` entry still "needed". Highest value, highest scrutiny.
5. **Raspberry Pi downstream** — diff `raspberrypi/linux` `rpi-7.0.y` against mainline for Pi-specific
   fixes Ubuntu lacks. Good source of `UBUNTU: SAUCE:` candidates.
6. **Your own episodes 5–7** — the bug you trip over while debugging is a legitimate candidate and
   makes the best story.

Subsystems worth watching on a Pi 4: `dwc2` (USB), `sdhci`/`bcm2835` (SD), `vc4`/`v3d` (display),
`genet` (ethernet), `brcmfmac` (WiFi), `bcm2835-thermal`, and
`arch/arm64/boot/dts/broadcom/bcm2711*`. (These are hunting grounds, not a claim a bug exists.)

**Score candidates before committing:**

| Criterion                                                   | Weight                        |
| ----------------------------------------------------------- | ----------------------------- |
| Reproducible on your exact Pi 4 + 26.04                     | must-have                     |
| Small: 1–3 commits, one subsystem                           | must-have                     |
| Real defect: crash, hang, wrong behaviour, data loss        | must-have                     |
| Upstream commit exists with `Fixes:` / `Cc: stable`         | strong plus                   |
| Already in the Ubuntu tree?                                 | disqualify (`git log --grep`) |
| Reviewer risk (touches core locking, ABI, or a huge series) | disqualify                    |

Avoid: pure style, `checkpatch` cosmetics, "enable this config" as your _signature_ (fine as a
warm-up, weak as a headline), and anything you cannot test.

### 7.3 File the Launchpad bug first

Every patch needs a dedicated LP bug targeted at the series and kernel. Copy the **current** SRU
template from a recently accepted kernel bug — the fields drift. Kernel SRU bugs look like:

```
== Impact ==
Ubuntu 26.04 on Raspberry Pi 4: <user-visible symptom>. Present since <version>.
Upstream fixed this in <commit> ("<subject>"), which is not in 7.0.0-10xx-raspi.

== Fix ==
Cherry-pick <sha> from <tree/branch>. <one sentence on what it changes>.

== Test Case ==
1. Flash ubuntu-26.04-preinstalled-server-arm64+raspi.
2. Install 7.0.0-10xx-raspi (unpatched): run <reproducer> → <observed>.
3. Install patched kernel: run <reproducer> → <expected>.
4. Attach UART log + dmesg for both runs.

== Regression Potential ==
<blast radius: which devices/configs use this code path, why the risk is low>

== Other Info ==
Patch on the list: <link>
```

Rules that get patches rejected: a BugLink in long form, a missing `Signed-off-by`, no provenance
line, or a bug that isn't targeted at the series.

### 7.4 The patch itself

Commit subject = **upstream's subject**, unchanged, for a cherry-pick. `UBUNTU: SAUCE:` is only for
code that is not in mainline. The `[SRU][R]` prefix belongs on the **email** subject, not the commit.

```text
mmc: bcm2835: <upstream subject verbatim>

BugLink: https://bugs.launchpad.net/bugs/2XXXXXX

<upstream commit message body, verbatim>

(cherry picked from commit <40-hex-sha>)
Signed-off-by: Your Name <you@example.com>
```

If it needed adjustment:

```text
(backported from commit <sha>)
[yourname: dropped the hunk touching <file>, not present in 7.0]
Signed-off-by: Your Name <you@example.com>
```

If it's your own non-upstream fix:

```text
UBUNTU: SAUCE: <subsystem>: <what you fixed>

BugLink: https://bugs.launchpad.net/bugs/2XXXXXX
...
Signed-off-by: Your Name <you@example.com>
```

CVE fixes put `CVE-YYYY-NNNNN` on its own line immediately before your sign-off.

### 7.5 Build and ABI

- Rebase on current `master-next` before building; the tree moves.
- Build **only** the raspi flavour to save time; full `binary` is fine for the final verification run.
- `skipabi=true skipmodule=true` for iteration. Do one **clean, unskipped** build before submitting —
  reviewers will ask.
- Keep the ABI suffix visible: `uname -a` must show `-raspi` and your build stamp. If the ABI bump is
  wrong the .debs won't install over the stock ones.
- Record the exact tree SHA in the bug. Reviewers reproduce from it.

### 7.6 Verification (this is the actual product)

SRU lives or dies on the test case. Build `scripts/verify.sh` that:

1. Asserts `uname -r` is the kernel under test (refuse to run otherwise).
2. Runs the reproducer, captures output + `dmesg` + UART log.
3. Prints `PASS`/`FAIL` with the exact command used.

Then produce a **before/after pair** with identical steps, identical board, both logs attached to the
bug. This is also your best B-roll: two logs side by side, one broken, one clean.

For a crash fix, include the oops text before and its absence after. For a hang, include the UART log
showing the last line before the hang and the successful boot after.

### 7.7 Submit

```bash
# cover letter + patch, correct prefix
git format-patch --cover-letter --subject-prefix='SRU][R][PATCH' -1
# edit 0000-cover-letter.patch: add BugLink + SRU justification
git send-email --suppress-cc=all --to=kernel-team@lists.ubuntu.com 000*.patch
```

The `]` trick: git wraps `--subject-prefix` in `[...]`, so `SRU][R][PATCH` renders as
`[SRU][R][PATCH]`. Verify with `git log --oneline -1` and `head -5 0001-*.patch` before sending.

Review etiquette that actually matters:

- Reply in-thread, below the quoted comment. No top-posting.
- Answer the technical question, not the tone. "You're right, `dev_err_probe()` is correct here — v2."
- Send v2 with a changelog under the `---` line: `v1 → v2: dropped the second hunk, added Fixes:`.
- Ask for a pre-review on `#ubuntu-kernel` (Libera) **before** filing, if you're unsure. A 5-minute
  sanity check from a team member saves a week.
- Two `Acked-by` = merged. If it stalls for >2 weeks, reply once, politely, with the test evidence.

### 7.8 If it's rejected

Publish it anyway — "my patch was rejected, here's what I got wrong" is stronger content than a
rubber-stamped merge, and it proves you can take review. Then pick a smaller candidate and go again.
Rejection reasons are usually scope, not competence: split the series, drop the unrelated hunk, or
target the right tree.

### 7.9 After the merge

- Add the commit link to `README.md` and the resume.
- Ask the reviewer (privately, brief) whether they'd be open to a referral or an informal chat about
  kernel roles. That is the actual point of the whole exercise.
- Second patch: different subsystem, or carry the same fix to noble's HWE 7.0 kernel (`[SRU][R/N]`),
  or to stonking (`[SRU][R/S]`) to demonstrate multi-series targeting.

---

## 8. 12-week checklist

**Week 0 — kit**

- [ ] Pi 4 + PSU + 2 SD cards + FT232H + relay in hand
- [ ] Server image flashed, `rpi-eeprom-update` ≥ 2022-11-25
- [ ] Wired, console working, `tio /dev/ttyUSB0` shows boot
- [ ] Recovery card labelled and put away

**Week 1 — harness + stock rebuild**

- [ ] Container builds `linux-raspi` `master-next` unmodified
- [ ] `.deb`s install, `uname -a` shows your build stamp
- [ ] `bootlab run` returns PASS from a scripted reset
- [ ] `docs/00-baseline.md` committed

**Week 2 — boot chain + start hunting**

- [ ] `docs/02-boot-chain.md` with the verified path firmware→kernel
- [ ] Episode 1 + 2 filmed
- [ ] 10 candidate patches scored in `patches/candidates.md`

**Week 3 — UART + crash**

- [ ] `docs/03-uart.md`, wiring diagram, `console.sh`
- [ ] `labs/01-null-deref` reproduces and is decoded to a source line
- [ ] Episodes 3 + 4 published

**Week 4 — hang**

- [ ] `labs/02-hang` reproduces; `initcall_debug` identifies the culprit
- [ ] Episode 5 published

**Week 5 — live kernel**

- [ ] kgdb breakpoint + backtrace working over the one UART
- [ ] Episode 6 published

**Week 6 — commit to the patch**

- [ ] One candidate chosen, reproducible before/after on stock kernel
- [ ] LP bug filed with SRU template
- [ ] Episode 7 published

**Week 7 — patch + verify**

- [ ] Patch rebased on current `master-next`, clean unskipped build
- [ ] `verify.sh` produces a before/after pair with logs
- [ ] `patches/` holds the final series

**Week 8 — submit**

- [ ] Cover letter + patch sent to `kernel-team@lists.ubuntu.com`
- [ ] Bug updated with the list link
- [ ] Episode 8 part A published

**Weeks 9–11 — review loop**

- [ ] Every review comment answered in-thread within 48 h
- [ ] v2 sent with changelog
- [ ] Episode 8 part B published
- [ ] `docs/07-backport.md` written with the real thread quoted

**Week 12 — package it**

- [ ] README 90-second pitch + merged/submitted status
- [ ] Resume bullets written
- [ ] Application sent (or referral conversation had)
- [ ] Optional episode 9: "what review taught me"

If you fall behind, cut episodes 6 and 9. Never cut the verification or the bug report.

---

## 9. Portfolio packaging

**README first screen:**

```
# pi4-kernel-lab
Ubuntu 26.04 kernel work on a Raspberry Pi 4: cross-built, UART-debugged,
one SRU patch submitted to the Ubuntu kernel team.
[merged commit] [Launchpad bug] [patch on the list] [8 episodes] [8 writeups]
```

**CI (cheap and honest):** GitHub Actions can't build a full kernel in 6 hours on 4 cores. Do this
instead: `scripts/checkpatch.pl` on `patches/`, `make dt_binding_check` on any DT change, and a
one-module cross build with ccache. Badge it "patch checks", not "kernel build".

**Writeups:** one post per episode, 800–1500 words, with the stack trace and the diff inline. Hiring
managers skim text; almost none will watch 20 minutes.

**Resume bullets (fill in real numbers):**

- Backported upstream fix `<sha>` into Ubuntu 26.04 `linux-raspi`; authored SRU justification and
  hardware verification; merged after kernel-team review.
- Built a reproducible cross-compile + serial-console test rig (arm64, FT232H, scripted reset) that
  turns a kernel build into a pass/fail in one command.
- Debugged arm64 boot failures and oopses on Raspberry Pi 4 using earlycon, initcall_debug, ftrace,
  kgdb, and post-mortem stack decoding.

**Application:** reference the LP bug and the list thread by URL, not "I have a YouTube channel".
Ask for feedback if rejected; the loop is C, debugging depth, packaging, and a "hardest bug" story
you will already have rehearsed on camera.

---

## 10. Risks and gotchas

| Risk                                   | Mitigation                                                                                                    |
| -------------------------------------- | ------------------------------------------------------------------------------------------------------------- |
| Full build eats a day                  | ccache + raspi-only flavour + `skipabi` for iteration                                                         |
| Tree moves under you                   | rebase on `master-next` right before building; record the SHA in the bug                                      |
| `.debs` won't install over stock (ABI) | match the ABI suffix; check `dpkg -l` before and after                                                        |
| Pi doesn't boot after install          | mount the FAT `system-boot` partition from the laptop, restore `vmlinuz`/initramfs; stock SD card as fallback |
| FT232H not enumerated                  | check EEPROM mode, FT_PROG to UART, `0403:6014` in `lsusb`                                                    |
| Console silent on `ttyAMA0`            | Bluetooth owns PL011; add `dtoverlay=disable-bt`, or use `ttyS0`                                              |
| Patch rejected on scope                | split it; publish the review anyway                                                                           |
| No good candidate found by week 6      | fall back to a bug you found in episodes 5–7 and write the `UBUNTU: SAUCE:` fix yourself                      |
| Burnout                                | 2 evenings/week hard cap; the patch matters more than the upload schedule                                     |
| Trademark                              | don't publish `.debs` labelled Ubuntu; publish scripts and patches                                            |

---

## 11. Money, briefly

AdSense on kernel content is roughly $2–8 RPM: 20k views/month ≈ $50–150. That is not a financial
plan at junior scale, and optimising for views will make the content worse.

Real revenue paths, in order: the job (the point), freelance kernel/embedded work inbound from the
channel, hardware sponsorship (Pi HATs, debug probes, SBC vendors), and a paid deep-dive course only
after ~10k subs. Monetise the credibility, not the views.

---

## 12. Decisions baked into this plan

1. **Server image**, not desktop — cleaner serial logs, faster iteration.
2. **`linux-raspi` on resolute**, not `linux-unstable` — SRU on a stable series is the real job.
3. **One patch, done end-to-end**, not three half-finished ones.
4. **Relay on RUN** for reset, not USB power switching.
5. **Container build** for packaging fidelity, cross toolchain inside it.

Open questions:

- English or Indonesian voiceover? (English widens the hiring audience; do both if you can afford the edit.)
- Do you already have the FT232H breakout, or should the plan assume a CH340 fallback for week 0?
- Want the `bootlab` + `scripts/` scaffolded as working code next, or the episode 1–2 scripts first?
