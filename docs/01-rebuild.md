# 01 — Rebuild: reproducing `7.0.0-1024-raspi`

Closes Episode 1 by reproducing the post-upgrade baseline kernel from [`docs/00-baseline.md`](00-baseline.md) (`7.0.0-1024.24`, `Ubuntu-raspi-7.0.0-1024.24`) using an Ubuntu 26.04 cross-build container on the Arch host, then booting the resulting `.deb`s on the Raspberry Pi 4 via `piboot-try`.

- **Target baseline:** `Linux pi 7.0.0-1024-raspi #24-Ubuntu SMP PREEMPT_DYNAMIC Tue Nov 10 17:46:38 UTC 2026 aarch64 GNU/Linux`
- **Source tree:** `work/resolute` at `Ubuntu-raspi-7.0.0-1024.24` (`2e59774b9`, `debian.raspi/changelog` header `linux-raspi (7.0.0-1024.24) resolute`)
- **Rebuilt on:** 2026-12-16 (booted on Pi 2026-12-18)
- **Cold build time:** not timed · **Warm (`ccache`) build time:** not timed

---

## Goal & constraints

1. **Match the baseline ABI/release string** (`7.0.0-1024-raspi`) so `dpkg -i` installs cleanly alongside/over the stock packages and `piboot-try` manages `current/` vs `old/`. Only the build stamp (`#...` / build date / builder) should differ.
2. **Isolate packaging dependencies** inside an `ubuntu:26.04` container (`containers/ubuntu-kernel.Dockerfile`) so the Arch host never accumulates conflicting `debhelper`/`fakeroot`/`aarch64-linux-gnu-gcc` versions.
3. **Skip `raspi-realtime` during iteration:** `debian.raspi/rules.d/arm64.mk` defines `flavours = raspi raspi-realtime`. Targeting `binary-raspi` (defined via `binary-%` in `debian/rules.d/2-binary-arch.mk`) builds only the `raspi` flavour we run on the Pi 4.

---

## Key facts (fill after boot)

| Fact | Stock baseline (`00-baseline.md`) | Rebuilt kernel |
|---|---|---|
| `uname -r` | `7.0.0-1024-raspi` | `7.0.0-1024-raspi` |
| `uname -v` | `#24-Ubuntu SMP PREEMPT_DYNAMIC Tue Nov 10 17:46:38 UTC 2026` | `#24 SMP PREEMPT_DYNAMIC Wed Dec 16 13:47:00 UTC 2026` |
| `dpkg -s linux-image-7.0.0-1024-raspi` | `7.0.0-1024.24` | `7.0.0-1024.24` (rebuilt in `ubuntu-kernel-2604`) |
| `piboot-try` `current/` → `old/` | `7.0.0-1024` (stock) in `current/` | Dec 18 rebuild in `current/`, Dec 1 stock in `old/` |
| Serial boot log | [`docs/logs/02-baseline.log`](logs/02-baseline.log) | `docs/logs/03-rebuild-boot.log` |

---

## Runbook

### 1. Verify the source tree

Confirm `work/resolute` is at `Ubuntu-raspi-7.0.0-1024.24` and `debian.raspi/changelog` starts with `7.0.0-1024.24`:

```bash
git -C work/resolute log -n 1 --oneline
head -n 5 work/resolute/debian.raspi/changelog
```

*(Note: seeing `-proposed tracker (LP: #2173367)` in `debian.raspi/changelog` is normal — Ubuntu kernel uploads enter `resolute-proposed` first and keep the same changelog when promoted to `-updates`.)*

### 2. Build the Ubuntu 26.04 container

[`containers/ubuntu-kernel.Dockerfile`](../containers/ubuntu-kernel.Dockerfile):

```dockerfile
FROM ubuntu:26.04
ENV DEBIAN_FRONTEND=noninteractive
RUN sed -i 's/^Types: deb$/Types: deb deb-src/' /etc/apt/sources.list.d/ubuntu.sources \
 && apt-get update \
 && apt-get build-dep -y linux \
 && apt-get install -y --no-install-recommends \
      gcc-aarch64-linux-gnu ccache fakeroot \
 && rm -rf /var/lib/apt/lists/*
```

Build the image:

```bash
podman build -t ubuntu-kernel-2604 -f containers/ubuntu-kernel.Dockerfile containers/
```

### 3. Cross-compile & package `binary-raspi`

Mount `work/` (not just `work/resolute`) into `/work` so the `.deb` outputs land in `work/` rather than the container's ephemeral filesystem, and mount `~/.cache/ccache-kernel` for persistent compiler caching.

Direct terminal command:

```bash
mkdir -p ~/.cache/ccache-kernel
podman run --rm -it \
  -v "$PWD/work:/work" \
  -v "$HOME/.cache/ccache-kernel:/ccache" \
  -w /work/resolute \
  ubuntu-kernel-2604 \
  bash -lc '
    eval "$(dpkg-architecture -s -aarm64)"
    export CROSS_COMPILE=aarch64-linux-gnu-
    export PATH=/usr/lib/ccache:$PATH
    export CCACHE_DIR=/ccache
    export MAKEFLAGS="-j$(nproc)"
    export LANG=C
    fakeroot debian/rules clean
    do_tools=false do_skip_checks=true fakeroot debian/rules binary-raspi
  '
```

Or via [`scripts/build.sh`](../scripts/build.sh) (which wraps the exact same `podman run` invocation):

```bash
./scripts/build.sh work/resolute
```

*(For a final clean SRU build with checks enabled, run `DO_SKIP_CHECKS=false ./scripts/build.sh work/resolute`.)*

### 4. Inspect the `.deb`s on the host

Before copying anything to the Pi, check that the packages are `arm64`, version `7.0.0-1024.24`, and carry the `raspi` flavour:

```bash
ls -lh work/*7.0.0-1024-raspi*.deb
dpkg-deb -I work/linux-image-7.0.0-1024-raspi_7.0.0-1024.24_arm64.deb
```

### 5. Install on the Pi 4 & capture serial boot

1. Start serial logging on the host **before** rebooting:

   ```bash
   picocom -b 115200 --logfile docs/logs/03-rebuild-boot.raw /dev/ttyUSB0
   ```

2. Over SSH, copy the image and modules `.deb`s to the Pi and install them:

   ```bash
   scp work/linux-image-7.0.0-1024-raspi_7.0.0-1024.24_arm64.deb \
       work/linux-modules-7.0.0-1024-raspi_7.0.0-1024.24_arm64.deb \
       drizkia@pi.local:~/
   ```

   On the Pi:

   ```bash
   sudo dpkg -i ~/linux-image-7.0.0-1024-raspi_7.0.0-1024.24_arm64.deb \
                ~/linux-modules-7.0.0-1024-raspi_7.0.0-1024.24_arm64.deb
   sudo reboot
   ```

   *(If `linux-modules-extra-7.0.0-1024-raspi_*.deb` is also produced and required by dependencies, include it in the `scp` and `dpkg -i` commands.)*

3. Watch the serial console through `piboot-try` / `tryboot`. If the rebuilt kernel fails to boot, `piboot-try` falls back to `old/` (stock `7.0.0-1024.24`), or you can recover with `sudo piboot-try --restore-old` / the untouched stock SD card.

4. After login, verify over serial:

   ```bash
   uname -a
   cat /proc/cmdline
   ls -la /boot/firmware/current /boot/firmware/old
   ```

5. Sanitize the raw serial capture before committing:

   ```bash
   ./scripts/sanitize-log.py docs/logs/03-rebuild-boot.raw docs/logs/03-rebuild-boot.log
   ```

---

## Common failure modes

- **`apt-get build-dep -y linux-raspi` fails on an `amd64` host:** `linux-raspi` is `arm64`-only, so `archive.ubuntu.com` does not carry `linux-raspi-headers-*` for `amd64`. Using `apt-get build-dep -y linux` in the Dockerfile plus `do_tools=false` during `debian/rules` (which skips cross-compiling userspace `usbip`/`cpupower` that would need `libudev-dev:arm64` / `libpci-dev:arm64`) resolves this cleanly.
- **Config/module checks abort `debian/rules`:** Expected when not reproducing Canonical's exact buildd environment or when testing custom debug configs; Ubuntu 26.04 unifies these checks under `do_skip_checks=true` (replacing older `skipabi`/`skipmodule` flags). Run with `DO_SKIP_CHECKS=false` for final SRU verification.
- **`dpkg -i` refuses or leaves old kernel active:** Check `uname -a`, `dpkg -l 'linux-*' | grep ^ii`, and `/boot/firmware/current/state`.

---

## Finding & verification

Captured in [`docs/logs/03-rebuild-boot.log`](logs/03-rebuild-boot.log):

```text
[    0.000000] Linux version 7.0.0-1024-raspi (root@7072d4c690dc) (aarch64-linux-gnu-gcc (Ubuntu 15.2.0-16ubuntu1) 15.2.0, GNU ld (GNU Binutils for Ubuntu) 2.46) #24 SMP PREEMPT_DYNAMIC Wed Dec 16 13:47:00 UTC 2026 (Ubuntu 7.0.0-1024.24-raspi 7.0.14)
...
drizkia@pi:~$ uname -a
Linux pi 7.0.0-1024-raspi #24 SMP PREEMPT_DYNAMIC Wed Dec 16 13:47:00 UTC 2026 aarch64 GNU/Linux
```

`piboot-try` rotated the Dec 1 stock `vmlinuz`, `initrd.img`, and DTBs into `/boot/firmware/old/` and booted the Dec 18 rebuild from `/boot/firmware/current/`.

## What I'd do differently

- Use `apt-get build-dep -y linux` (not `linux-raspi`) in the `amd64` container from the start, and pass `do_tools=false do_skip_checks=true` via `scripts/build.sh` for fast `binary-raspi` iteration.

## Next

With the build → install → serial-boot loop working, move straight to **Episode 2 (`docs/02-bug-hunt.md`)**:
- Fetch `master-next` in `work/resolute`.
- Boot a `CONFIG_KASAN=y` + `CONFIG_PROVE_LOCKING=y` debug kernel on the Pi 4.
- Triage open `linux-raspi` Launchpad bugs and the leads in [`docs/00-baseline.md`](00-baseline.md).
