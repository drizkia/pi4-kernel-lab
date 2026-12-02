# Pi 4 Kernel Lab — 8-week pivot plan

**North star:** produce **at least one real patch submitted to the Ubuntu kernel team (and upstream Linux if it is your own fix) and carried through public review** — merged if they take it, and the review thread either way. Everything else — the videos, the build container, the UART rig — exists to make that work verifiable and to make you the obvious junior kernel engineer candidate.

- Host: ASUS M5406WA, Omarchy (Arch), Zen 5, 12C/24T
- Target: Raspberry Pi 4B (4 GB), Ubuntu 26.04.1 LTS "Resolute Raccoon", **`7.0.0-1024-raspi`** (`7.0.0-1024.24`)
- Console: FT232H on GPIO14/15 (`ttyS0` mini-UART, 115200 8N1)
- Signature project: **Real Pi 4 bug reproduction + upstream/SRU patch into `linux-raspi` (`resolute`)**
- Output: 4 tight episodes (+ optional follow-up), 1 repo, 1+ Launchpad bug, 1+ patch on `kernel-team@lists.ubuntu.com` (and `lore.kernel.org` if authored)

---

## 0. Definition of done

Two tiers, because only one of them is under your control.

**You control these — ship all of them or the portfolio is not finished:**

- [ ] Container cross-build reproduces stock `linux-raspi` (`7.0.0-1024.24` / current `master-next`) and boots on the Pi 4 via `piboot-try`.
- [ ] A Launchpad bug with a complete **SRU template** for a real, reproducible Pi 4 defect.
- [ ] A patch **submitted to `kernel-team@lists.ubuntu.com`** in Canonical's exact stable/SRU format (and submitted **upstream first** if it is a new fix).
- [ ] Before/after evidence captured over UART: same reproducer, same board, `uname -a` in the log.
- [ ] 4 published episodes + matching written notes (`docs/`), each linking a commit, a log, and a diff.
- [ ] `README.md` a hiring manager can skim in 60–90 seconds: the bug, the patch, the mailing-list thread, and the best video.

**The team controls these — aim for them, never promise them:**

- [ ] One, then two `Acked-by` from Canonical engineers (or upstream `Reviewed-by` / merge).
- [ ] The patch landing in `master-next` (ships in the next upload).
- [ ] Merged and present in a released `linux-raspi` update.

A rejected or revised patch with a public, technical review thread still satisfies every box in the first tier. That is the honest bar: **submitted and reviewed**, not **merged**.

Stretch: a second patch in a different subsystem (or a mainline `KASAN`/`lockdep`/`kselftest` fix + SRU), or multi-series targeting (`[SRU][R/S]` or HWE).

---

## 1. Why this pivot

- **Invert the order:** The original 12-week plan spent 6 weeks on staged labs (`labs/01-null-deref`, `labs/02-hang`, `labs/03-kgdb`) and 8 long episodes before even picking a real bug. Video editing easily consumes 150–250 hours and risks stalling before a single patch is sent.
- **Keep the hardware investment:** Baseline bring-up on the Pi 4 + FT232H is **already complete** (`docs/00-baseline.md`). Keep the physical Pi 4 + `linux-raspi` track, skip synthetic labs, and jump straight to reproducing the build and hunting real bugs.
- **Hiring managers skim, they don't binge-watch:** They spend 60–90 seconds on `README.md`, open your Launchpad bug and mailing-list (`lore.kernel.org` / `kernel-team`) threads, and maybe watch 3–5 minutes of one video. Four focused, real-bug episodes beat eight tutorial episodes.

Rule for every episode: **no staged failures.** Real boot surprises, real `KASAN`/`lockdep`/serial traces, real review comments.

---

## 2. Lab & current baseline (DONE)

Baseline capture completed on `2026-12-01` and documented in [`docs/00-baseline.md`](docs/00-baseline.md).

### Hardware & wiring (3.3V logic only — never RS-232 levels)

| Pi 4 40-pin | Signal | FT232H |
|---|---|---|
| pin 6 | GND | GND |
| pin 8 | GPIO14 / TXD | RXD |
| pin 10 | GPIO15 / RXD | TXD |
| — | 3V3 reference | VCCIO (3.3V), **not** VCC |

- **Board:** Raspberry Pi 4B, 4 GB (3.7 GiB usable), Boot EEPROM `2026-05-17`
- **PSU & storage:** Official 5V/3A USB-C PSU, 2 × microSD (stock recovery card + lab card)
- **OS:** `ubuntu-26.04-preinstalled-server-arm64+raspi.img.xz` (server image: ~24 s serial login, no desktop noise, cloud-init headless seed)
- **Running kernel:** `7.0.0-1024-raspi` (`7.0.0-1024.24`), upgraded from `7.0.0-1017` via `piboot-try` (`tryboot_a_b=1`)
- **Console:** `ttyS0` (mini-UART; Bluetooth keeps `ttyAMA0` unless `dtoverlay=disable-bt` is added)
- **Config highlights:** `CONFIG_GDB_SCRIPTS=y`, `CONFIG_IKCONFIG` is not set (use `/boot/config-$(uname -r)`)

### Boot safety & reset

- Ubuntu 26.04 on Pi 4 uses **`piboot-try` A/B boot sets** (`current/` and `old/` under `/boot/firmware`). Upgrading or testing a kernel keeps the previous working set in `old/`, and `sudo piboot-try --restore-old` (or restoring `current/` from the host) recovers a bad kernel.
- Add a USB relay across the **RUN** pads only if you end up running an automated `git bisect`. Do not spend a week building CI hardware before you have a bug to bisect.

---

## 3. Host & build setup (Omarchy / Arch)

The host handles hardware, git, serial capture, and inspection. Kernel compilation and Debian packaging run inside an Ubuntu 26.04 container so toolchain versions never drift from Canonical's buildds.

### 3.1 Host packages

```bash
sudo pacman -S --needed git podman picocom python-pyserial gdb ccache dpkg dtc
sudo usermod -aG uucp "$USER"
sudo usermod --add-subuids 100000-165535 --add-subgids 100000-165535 "$USER"
```

Keep `debhelper`, `fakeroot`, and `aarch64-linux-gnu-gcc` **off** the Arch host — all of those live in the container. Also configure `git send-email` on the host early and test it by emailing a patch to yourself.

### 3.2 Build container (`containers/ubuntu-kernel.Dockerfile`)

```dockerfile
FROM ubuntu:26.04
ENV DEBIAN_FRONTEND=noninteractive
RUN sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/ubuntu.sources \
 && apt-get update \
 && apt-get build-dep -y linux-raspi \
 && apt-get install -y --no-install-recommends gcc-aarch64-linux-gnu ccache \
 && rm -rf /var/lib/apt/lists/*
```

### 3.3 Source tree (`work/resolute`)

`work/resolute` is cloned from `https://git.launchpad.net/~ubuntu-kernel/ubuntu/+source/linux-raspi/+git/resolute` (`master-next`).

Note: `work/resolute` started at tag `Ubuntu-raspi-7.0.0-1023.23`, while the Pi upgraded to **`7.0.0-1024.24`**. Fetch/update `master-next` (or fetch tag `Ubuntu-raspi-7.0.0-1024.24`) before Episode 1's rebuild so the built `.deb` matches the baseline `uname -r`. Note that `work/resolute` is currently a shallow/grafted clone — unshallow (`git fetch --unshallow`) when you need full commit history or `git bisect`.

### 3.4 Fast inner loop vs clean SRU build

- **Iteration:** build only the `raspi` flavour with `ccache` and `skipabi=true skipmodule=true`.
- **Debug kernel (for bug hunting):** build a second flavour/config with `CONFIG_KASAN=y` and `CONFIG_PROVE_LOCKING=y` (`lockdep`) to actively surface bugs on the Pi 4.
- **Final SRU verification:** run one **clean, unskipped** `debian/rules binary` build on current `master-next` before submitting.

---

## 4. Repo layout

```text
~/Data/pi4-kernel-lab/
├── PLAN.md                    # this document, the plan of record
├── README.md                  # 60-second pitch + episode table + bug/patch links
├── docs/
│   ├── 00-baseline.md         # DONE: known-good 7.0.0-1024-raspi baseline
│   ├── 01-rebuild.md          # Ep 1: container build, A/B install, ABI proof
│   ├── 02-bug-hunt.md         # Ep 2: hunting + reproducing a real Pi 4 defect
│   ├── 03-sru-patch.md        # Ep 3: fix, LP bug, SRU template, before/after UART
│   ├── 04-review.md           # Ep 4: mailing-list review thread (v1 -> v2)
│   ├── baseline/              # captured pre-boot and post-boot artefacts
│   ├── episodes/              # lean shot lists / beats
│   └── logs/                  # sanitized boot & evidence logs (tracked)
├── bootlab/                   # minimal serial capture / bisect helper (build only if needed)
├── containers/                # ubuntu-kernel.Dockerfile
├── scripts/
│   ├── preflight.sh           # DONE: host/serial/disk checks
│   ├── sanitize-log.py        # DONE: ANSI strip + secret redaction
│   ├── build.sh               # container cross-build + ccache
│   ├── install.sh             # scp .debs + dpkg -i + piboot-try reboot
│   └── verify.sh              # before/after reproducer, writes PASS/FAIL report
├── patches/                   # candidate notes + final SRU .patch series
├── assets/                    # wiring & boot diagrams, thumbnails
└── work/                      # git-ignored: kernel tree + .debs (~20+ GB)
```

Keep `bootlab/` minimal. Do not build a custom CI daemon or relay driver unless a `git bisect` requires unattended reboots.

Every `docs/0N-*.md` follows: **symptom → hypothesis → instrument → finding → fix → what I'd do differently.**

---

## 5. Season 1 — 4 tight episodes (+ optional Ep 5)

Publish only around real milestones. **Never let filming delay bug hunting or patch submission.**

| # | Title | Target length | The moment that sells it | Deliverable |
|---|---|---|---|---|
| 1 | The lab & reproducing Ubuntu's Pi 4 kernel | 10–12 min | Real first-boot surprises (`7.0.0-1017` → `1024` `tryboot`) + your rebuilt `7.0.0-1024-raspi` booting over UART | `docs/00-baseline.md`, `docs/01-rebuild.md`, `scripts/build.sh` |
| 2 | Hunting a real Pi 4 kernel bug over one wire | 10–12 min | Real `dmesg`/`KASAN`/`lockdep` or `initcall`/driver failure on `7.0.0-1024-raspi` decoded to source lines | `docs/02-bug-hunt.md`, LP bug |
| 3 | Patching Ubuntu's kernel (and sending it for review) | 12–15 min | Side-by-side before/after UART logs + `git send-email` to `kernel-team@lists.ubuntu.com` (and upstream) | `docs/03-sru-patch.md`, `patches/`, `scripts/verify.sh` |
| 4 | What kernel maintainers said about my patch (`v1 → v2`) | 8–10 min | Real public review comments from Canonical / upstream maintainers and your `v2` fix | `docs/04-review.md` |
| 5 *(stretch)* | Landing a second fix in a different subsystem | 8–10 min | Second merged/reviewed patch proving #1 wasn't luck | Second LP bug / `lore.kernel.org` link |

Notes on Ep 1:
- You already captured the baseline (`docs/00-baseline.md`, `01-first-boot.log`, `02-baseline.log`), including three genuine deviations (`netplan` first-boot race, `unattended-upgrades` lock race, and `piboot-try` taking two reboots).
- Folding the `7.0.0-1024.24` kernel rebuild into Ep 1 turns it from a generic setup vlog into a complete technical artifact: *"stock `7.0.0-1024-raspi` baseline → my own `7.0.0-1024-raspi` build booting identically over UART."*

---

## 6. Signature project — hunting, fixing, and submitting

### 6.1 Bug-hunting priorities (start immediately after Ep 1 build boots)

Order of preference — optimize for **real impact** and **high acceptance odds**:

1. **Open Launchpad bugs against `linux-raspi`** (`bugs.launchpad.net/ubuntu/+source/linux-raspi`):
   - A user-reported Pi 4 bug that reproduces on your board and lacks an Ubuntu patch is the cleanest SRU story: the impact is already real and documented.
2. **Active instrumentation on your Pi 4 (`KASAN` + `lockdep` + `kselftest`):**
   - Boot `linux-raspi` with `CONFIG_KASAN=y` and `CONFIG_PROVE_LOCKING=y`. Run `tools/testing/selftests` plus Wi-Fi (`brcmfmac`), USB (`dwc2`), display (`vc4`/`v3d`), ethernet (`genet`), and thermal/SD stress.
   - Any real warning, use-after-free, out-of-bounds read, or lock inversion on `7.0.0-1024-raspi` can become an **upstream fix + Ubuntu SRU**.
3. **Leads already visible in `docs/00-baseline.md`:**
   - `brcmfmac` (`brcmf_cfg80211_reg_notifier: Firmware rejected country setting` / `brcmf_set_channel … reason -52` under `regdomain=ID`).
   - `Malformed early option 'numa'` (`numa=fake=2` passed by Pi firmware on every boot).
   - Imager writing `ds=nocloud;i=…` into inert root `cmdline.txt` while `os_prefix=current/` is active (check whether this affects `cloud-init`/first-boot `wlan0` on fresh flash — note this may be an Imager/flash-kernel/cloud-init bug rather than kernel, so verify scope before investing).
4. **Mainline / `raspberrypi/linux` fixes missing from `work/resolute`:**
   - Diff `v7.0..mainline` or `raspberrypi/linux` (`rpi-7.0.y`) against `work/resolute` in `drivers/mmc/host`, `drivers/usb/dwc2`, `drivers/gpu/drm/vc4`, `drivers/net/ethernet/broadcom`, `drivers/net/wireless/broadcom/brcm80211`, and `arch/arm64/boot/dts/broadcom/bcm2711*`.
   - **Avoid** random cherry-picks already queued in `stable-queue` unless tied to an active Launchpad bug — Canonical syncs upstream `-stable` in batches and may decline standalone cherry-picks for already-queued stable commits.

### 6.2 Upstream-first rule for self-authored fixes

- **Do not** submit a brand-new `UBUNTU: SAUCE:` fix unless it is strictly Ubuntu-specific packaging/config. Canonical avoids new `SAUCE` patches because of rebase debt.
- If you write your own fix:
  1. Run `scripts/checkpatch.pl` and `scripts/get_maintainer.pl`.
  2. Send it **upstream first** to the Linux subsystem list (`lore.kernel.org`) with `git send-email`.
  3. Reference the upstream submission (or accepted commit) in your Launchpad SRU bug and `[SRU][R][PATCH]` email.

### 6.3 Launchpad bug + SRU format

File the Launchpad bug targeted at `linux-raspi` (`resolute`) using the current SRU template (`== Impact ==`, `== Fix ==`, `== Test Case ==`, `== Regression Potential ==`, `== Other Info ==`).

Commit formatting rules:
- **Upstream cherry-pick:** keep upstream subject verbatim, add `BugLink: https://bugs.launchpad.net/bugs/2XXXXXX`, upstream body, `(cherry picked from commit <40-hex-sha>)`, and your `Signed-off-by:`.
- **Adjusted backport:** use `(backported from commit <sha>)` + `[yourname: explanation]` above `Signed-off-by:`.
- **Email subject:** `git format-patch --cover-letter --subject-prefix='SRU][R][PATCH' -1` → `[SRU][R][PATCH] ...` sent to `kernel-team@lists.ubuntu.com`.

### 6.4 Review etiquette

- Reply inline (no top-posting) within 24–48 hours.
- Address the technical point directly and send `v2` with a changelog below `---`.
- Use `#ubuntu-kernel` on Libera.Chat for quick sanity checks before filing if unsure about series targeting or SRU eligibility.

---

## 7. 8-week execution checklist

**Week 0 — Hardware & baseline (DONE)**

- [x] Pi 4B + PSU + 2 microSDs + FT232H wired and verified (`scripts/preflight.sh`)
- [x] Stock recovery card set aside; server image flashed (`2026-12-01`)
- [x] First boot + post-upgrade baseline (`7.0.0-1024-raspi`) captured over UART (`docs/logs/01-first-boot.log`, `docs/logs/02-baseline.log`)
- [x] `docs/00-baseline.md` and `docs/baseline/post-boot/` committed

**Week 1 — Reproducible build loop (Ep 1 completion)**

- [ ] Fetch/update `work/resolute` to `Ubuntu-raspi-7.0.0-1024.24` (current `master-next`)
- [ ] Write `containers/ubuntu-kernel.Dockerfile`, `scripts/build.sh`, and `scripts/install.sh`
- [ ] Cross-compile unmodified `linux-raspi`, install `.deb`s via `piboot-try`, boot over UART, verify `uname -a` matches `7.0.0-1024-raspi` with your build stamp
- [ ] Write `docs/01-rebuild.md` and film/edit **Episode 1**

**Weeks 2–3 — Bug hunting & reproduction**

- [ ] Configure and test `git send-email` + Launchpad account + `kernel-team@lists.ubuntu.com` subscription
- [ ] Build a `CONFIG_KASAN=y` + `CONFIG_PROVE_LOCKING=y` debug kernel and run `kselftest` + driver stress on Pi 4
- [ ] Audit open `linux-raspi` Launchpad bugs + `docs/00-baseline.md` leads + upstream `v7.0..mainline` diff (`patches/candidates.md`)
- [ ] Lock onto 1 real, reproducible Pi 4 defect and capture failing UART/`dmesg` log (`docs/02-bug-hunt.md`)
- [ ] Publish **Episode 2**

**Weeks 4–5 — Fix, verify, and submit**

- [ ] Write/cherry-pick the fix; if authored, submit upstream first (`scripts/get_maintainer.pl` + `git send-email`)
- [ ] Rebase on current `master-next`, run one **clean, unskipped** `debian/rules binary` build
- [ ] Write `scripts/verify.sh` and capture identical before/after UART logs on the Pi 4
- [ ] File Launchpad bug with full SRU template; save final series in `patches/`
- [ ] Submit `[SRU][R][PATCH]` to `kernel-team@lists.ubuntu.com` and link it in the LP bug
- [ ] Write `docs/03-sru-patch.md` and publish **Episode 3**

**Weeks 6–7 — Code review loop**

- [ ] Answer all maintainer feedback in-thread; ship `v2` if requested
- [ ] Write `docs/04-review.md` quoting the real technical review
- [ ] Publish **Episode 4**

**Week 8 — Stretch & portfolio packaging**

- [ ] *(Stretch)* Hunt/submit a second patch in another subsystem (or port SRU to another series)
- [ ] Finalize `README.md` (60-second hiring-manager skim: LP bug, list/LKML links, before/after evidence, 4 episodes)
- [ ] Update resume bullets with exact commit SHAs, LP bug numbers, and list URLs; apply / reach out

---

## 8. Portfolio packaging & CI

- **CI (`.github/workflows/ci.yml`):** Run `checkpatch.pl` on `patches/`, `dt_binding_check` if touching DT, and `python3 -m py_compile` / `shellcheck` on `scripts/`. Do not try to run a 40-minute kernel build on GitHub Actions.
- **Trademark:** Never distribute Ubuntu-branded `.deb` binaries from this repo; publish only scripts, configs, logs, writeups, and `.patch` files.
- **README first screen:** Put the Launchpad bug link, upstream `lore.kernel.org` / Ubuntu `kernel-team` list link, and a 3-bullet technical summary above the fold.
