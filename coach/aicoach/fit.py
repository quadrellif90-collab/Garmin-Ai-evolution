"""FIT reader: the record fields of a ride, with no third-party dependency.

A FIT file is a header followed by messages: a definition says how a message is laid out,
its data messages carry the values. Only the record message (global 20) is used here: the
parser keeps every definition, decodes the record and skips the others by size.

Nothing is guessed. A field the file does not carry is absent from the record, and a file
with no record message gives an empty list, not zeros: the same rule as `--` on the
device (docs/01-product-spec.md §7).
"""
from __future__ import annotations

import struct
from pathlib import Path
from typing import Iterable

RECORD_GLOBAL = 20

# Field number -> (factor, offset) applied after decoding. These are the FIT profile
# scales for the record fields the coach uses (altitude, distance, speed, enhanced).
_SCALE = {
    2: (0.2, -500.0),      # altitude, uint16
    5: (0.01, 0.0),        # distance, uint32
    6: (0.001, 0.0),       # speed, uint16
    73: (0.001, 0.0),       # enhanced_speed, uint32
    78: (0.2, -500.0),      # enhanced_altitude, uint32
}

_SIGNED = (0x01, 0x83, 0x85, 0x8E)
_UINT = (0x00, 0x02, 0x84, 0x86, 0x8A, 0x8B, 0x8C, 0x8F, 0x90)


def _decode(arch: int, base: int, raw: bytes):
    order = "little" if arch == 0 else "big"
    if base in (0x88, 0x89):
        fmt = ("<" if arch == 0 else ">") + ("f" if base == 0x88 else "d")
        return struct.unpack(fmt, raw)[0]
    if base in _SIGNED or base in _UINT:
        return int.from_bytes(raw, order, signed=base in _SIGNED)
    return raw


def _scale(number: int, value):
    factor = _SCALE.get(number)
    if factor is None or not isinstance(value, (int, float)):
        return value
    mul, add = factor
    return value * mul + add


def _fields_size(fields) -> int:
    return sum(size for _, size, _ in fields)


def read_fit(path) -> list[dict]:
    """All the record messages of a FIT file, in file order."""
    data = Path(path).read_bytes()
    if len(data) < 12 or data[8:12] != b".FIT":
        raise ValueError(f"not a FIT file: {path}")

    header_size = data[0]
    if header_size < 12 or header_size > len(data):
        header_size = 12

    pos = header_size
    definitions: dict[int, tuple[int, int, list]] = {}
    records: list[dict] = []

    while pos < len(data):
        header = data[pos]
        pos += 1

        if header & 0x80:
            # compressed timestamp header: local type in bits 0-1, offset in bits 1-5.
            # An Edge writes the normal header, so it is skipped by size, never
            # decoded with a guessed timestamp.
            definition = definitions.get(header & 0x03)
            if definition is None:
                continue
            pos += _fields_size(definition[2])
            continue

        local = header & 0x0F

        if header & 0x40:
            if pos + 5 > len(data):
                break
            arch = data[pos + 1]
            pos += 2
            gmsg = int.from_bytes(data[pos:pos + 2], "little" if arch == 0 else "big")
            pos += 2
            count = data[pos]
            pos += 1
            fields = []
            for _ in range(count):
                if pos + 3 > len(data):
                    return records
                fields.append((data[pos], data[pos + 1], data[pos + 2]))
                pos += 3
            definitions[local] = (gmsg, arch, fields)
            continue

        definition = definitions.get(local)
        if definition is None:
            raise ValueError("data message without a definition")
        gmsg, arch, fields = definition
        values: dict[int, object] = {}
        for number, size, base in fields:
            raw = data[pos:pos + size]
            pos += size
            if len(raw) < size:
                return records
            values[number] = _scale(number, _decode(arch, base, raw))
        if gmsg == RECORD_GLOBAL:
            records.append(values)

    return records


def power_stream(records: Iterable[dict]) -> list[float]:
    """The power of every record, in order; a record without power is skipped."""
    return [float(r[7]) for r in records if 7 in r]


def ride_streams(target) -> list[list[float]]:
    """Power streams of every FIT file under a path (a file or a folder)."""
    path = Path(target)
    files = [path] if path.is_file() else sorted(path.rglob("*.fit"))
    streams = []
    for file in files:
        try:
            stream = power_stream(read_fit(file))
        except (ValueError, OSError):
            continue
        if len(stream) >= 120:
            streams.append(stream)
    return streams
