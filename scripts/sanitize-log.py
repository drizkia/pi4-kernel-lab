#!/usr/bin/env python3
"""Strip terminal control sequences from a serial capture and redact secrets.

A picocom log records everything the board sends, including the escape
sequences its shell emits and anything you happened to `cat`. That makes the
file hard to read and, if you inspected the cloud-init seed on the console,
it makes the file a credential leak.

Usage: sanitize-log.py RAW [OUT]

Removes OSC/CSI/ESC sequences, resolves backspaces, normalises line endings,
and replaces password values with <redacted>.
"""

import re
import sys

OSC = re.compile(r"\x1b\][^\x07\x1b]*(?:\x07|\x1b\\)")
# DCS / SOS / PM / APC: terminal capability replies end up in the capture too.
STR = re.compile(r"\x1b[P^_X][^\x1b]*(?:\x1b\\)", re.S)
CSI = re.compile(r"\x1b\[[0-9;?]*[ -/]*[@-~]")
ESC = re.compile(r"\x1b[@-Z\\-_]")

REDACTIONS = [
    # password: "value"  /  password: 'value'  /  password: value
    (re.compile(r"""password:\s*(?:"[^"]*"|'[^']*'|\S+)"""), 'password: "<redacted>"'),
]


def redact(text: str) -> str:
    for pattern, replacement in REDACTIONS:
        text = pattern.sub(replacement, text)
    return text


def clean(data: bytes) -> str:
    text = data.decode("utf-8", "replace")
    text = OSC.sub("", text)
    text = STR.sub("", text)
    text = CSI.sub("", text)
    text = ESC.sub("", text)

    # Resolve backspaces the way a terminal would, one character at a time.
    out: list[str] = []
    for ch in text:
        if ch == "\b":
            if out:
                out.pop()
        else:
            out.append(ch)
    text = "".join(out)

    text = text.replace("\r\n", "\n").replace("\r", "\n")

    # Drop any remaining control characters except tab and newline.
    text = "".join(c for c in text if c in "\n\t" or ord(c) >= 32)
    # Serial drops bytes mid-sequence on reset; the leftovers are noise.
    text = text.replace("\ufffd", "")
    # A truncated reboot message can swallow the next boot's first newline.
    text = re.sub(r"(?m)(?<!^)(\[\s+0\.000000\] Booting Linux)", r"\n\1", text)
    return redact(text)


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__.strip(), file=sys.stderr)
        return 2

    raw = sys.argv[1]
    with open(raw, "rb") as fh:
        cleaned = clean(fh.read())

    if len(sys.argv) > 2:
        with open(sys.argv[2], "w", encoding="utf-8") as fh:
            fh.write(cleaned)
    else:
        sys.stdout.write(cleaned)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
