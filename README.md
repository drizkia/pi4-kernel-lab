# pi4-kernel-lab

Ubuntu 26.04 kernel work on a Raspberry Pi 4: cross-built from an Arch host, debugged over a
single UART wire, and turned into an upstream / Ubuntu SRU patch for the kernel team.

**Status:** Week 1 — hardware baseline captured on `7.0.0-1024-raspi` ([`docs/00-baseline.md`](docs/00-baseline.md)). Next: container cross-build & bug hunting.

| | |
|---|---|
| Target | Ubuntu 26.04.1 LTS "Resolute Raccoon", `linux-raspi` (`7.0.0-1024-raspi`) |
| Board | Raspberry Pi 4B (4 GB) |
| Host | ASUS M5406WA, Omarchy (Arch), x86_64 |
| Console | FT232H, GPIO14/15, `ttyS0` 115200 8N1 |
| Deliverable | 1+ real Pi 4 kernel patch (upstream + Ubuntu SRU) + 4 episodes + writeups |

## The arc

1. The lab, baseline, and reproducing Canonical's `7.0.0-1024-raspi` build
2. Hunting and reproducing a real Pi 4 kernel bug (`KASAN` / `lockdep` / Launchpad / UART)
3. Fixing, verifying (before/after UART), and submitting the patch (upstream + Ubuntu SRU)
4. Surviving public kernel code review (`v1 → v2`)

Plan of record and 8-week checklist: [`PLAN.md`](PLAN.md).

## Layout

```text
PLAN.md                  the plan of record (8-week pivot plan)
docs/
  00-baseline.md         known-good 7.0.0-1024-raspi state (captured)
  baseline/              pre-boot seed & post-boot system artefacts
  episodes/              shot lists and scripts
  logs/                  sanitized serial boot logs kept as evidence
bootlab/                 minimal serial capture / bisect helper (if needed)
containers/              Ubuntu 26.04 cross-build image
scripts/                 preflight / sanitize / build / install / verify
patches/                 candidate notes + the SRU series (.patch files)
assets/                  diagrams, thumbnails
work/                    kernel tree + build output (git-ignored, ~20+ GB)
```

## Reproduce it

```bash
podman build -t ubuntu-kernel-2604 containers/
./scripts/build.sh work/resolute
```

(Build and install scripts land in Episode 1; [`scripts/preflight.sh`](scripts/preflight.sh) and [`scripts/sanitize-log.py`](scripts/sanitize-log.py) are live.)

## Links

- Plan: [`PLAN.md`](PLAN.md)
- Baseline: [`docs/00-baseline.md`](docs/00-baseline.md)
- Launchpad bug: TODO
- Patch on the list: TODO
- Episodes: TODO

## Licence

Code and scripts: MIT. Text and video: CC BY-SA 4.0. No Ubuntu-branded binaries are
redistributed from this repo.
