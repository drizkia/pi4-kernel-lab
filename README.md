# pi4-kernel-lab

Ubuntu 26.04 kernel work on a Raspberry Pi 4: cross-built from an Arch host, debugged over a
single UART wire, and turned into one SRU patch for the Ubuntu kernel team.

**Status:** week 0 — lab being assembled. No patch yet. This README is updated at every gate.

| | |
|---|---|
| Target | Ubuntu 26.04 LTS "Resolute Raccoon", `linux-raspi` (7.0.0-10xx-raspi) |
| Board | Raspberry Pi 4B |
| Host | ASUS M5406WA, Omarchy (Arch), x86_64 |
| Console | FT232H, GPIO14/15, 115200 8N1 |
| Deliverable | one merged Ubuntu kernel patch + 8 episodes + 8 writeups |

## The arc

1. The lab — hardware, wiring, first boot, baseline
2. Reproducing Canonical's build — cross-compile, package, install, boot
3. What actually boots — EEPROM → firmware → kernel
4. Seeing the first line of boot — UART in depth
5. Reading an arm64 oops without guessing
6. Debugging a boot that prints nothing
7. A live kernel — ftrace and kgdb over one wire
8. Getting a patch into Ubuntu

Full plan, budget, and the 12-week checklist: [`PLAN.md`](PLAN.md).

## Layout

```
PLAN.md                  the plan of record
docs/
  00-baseline.md         known-good state before any kernel work
  episodes/              shot lists and scripts
  logs/                  boot logs kept as evidence
bootlab/                 reset + capture + verdict harness
containers/              Ubuntu 26.04 build image
scripts/                 build / install / console / verify
labs/                    deliberate breakage, one dir per experiment
patches/                 the SRU series, as .patch files
assets/                  diagrams, thumbnails
work/                    kernel tree + build output (git-ignored, ~20 GB)
```

## Reproduce it

```bash
podman build -t ubuntu-kernel-2604 containers/
./scripts/build.sh work/linux-raspi
```

(TODO once the scripts land.)

## Links

- Plan: [`PLAN.md`](PLAN.md)
- Launchpad bug: TODO
- Patch on the list: TODO
- Episodes: TODO

## Licence

Code and scripts: MIT. Text and video: CC BY-SA 4.0. No Ubuntu-branded binaries are
redistributed from this repo.
