#!/usr/bin/env python3
"""Build bundled prayer tables from the original indexed city JSON files."""

import argparse
import json
import struct
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1] / "assets" / "prayer_tables"
FIRST_DAY = struct.Struct("<6H")


def pack(times: list[int]) -> bytes:
    """Six initial minutes, then LSB-first deltas or escape 7 + absolute uint16."""
    data = bytearray(FIRST_DAY.pack(*times[:6]))
    bits = size = 0
    for i in range(6, len(times)):
        code = times[i] - times[i - 6] + 3
        if 0 <= code < 7:
            bits |= code << size
            size += 3
        else:
            bits |= (7 | times[i] << 3) << size
            size += 19
        while size >= 8:
            data.append(bits & 255)
            bits >>= 8
            size -= 8
    if size:
        data.append(bits)
    return bytes(data)


def unpack(data: bytes, days: int) -> list[int]:
    times = list(FIRST_DAY.unpack_from(data))
    offset = FIRST_DAY.size * 8

    def read(width: int) -> int:
        nonlocal offset
        start = offset // 8
        end = (offset + width + 7) // 8
        if end > len(data):
            raise ValueError("truncated bit stream")
        value = int.from_bytes(data[start:end], "little") >> (offset % 8)
        offset += width
        return value & ((1 << width) - 1)

    while len(times) < days * 6:
        code = read(3)
        times.append(read(16) if code == 7 else times[-6] + code - 3)
    padding = len(data) * 8 - offset
    if padding >= 8 or (padding and read(padding)):
        raise ValueError("extra bytes or nonzero padding")
    return times


def indexed_days() -> dict[str, int]:
    result = {}
    for index in sorted(ROOT.glob("*.json")):
        for place in json.loads(index.read_bytes()).get("places", []):
            if not isinstance(place, dict) or not place.get("file"):
                continue  # Calculated on demand.
            file = place["file"]
            days = place["days"]
            if type(days) is not int or days <= 0 or file in result:
                raise ValueError(f"{index}: invalid days or duplicate {file}")
            result[file] = days
    files = {f"cities/{p.name}" for p in (ROOT / "cities").glob("*.json")}
    if not files or files != result.keys():
        raise ValueError(f"index/source mismatch: {sorted(files ^ result.keys())}")
    return result


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--check", action="store_true", help="verify without writing")
    args = parser.parse_args()
    output = ROOT / "packed"
    generated = {}
    original = 0
    for file, days in indexed_days().items():
        source = (ROOT / file).read_bytes()
        original += len(source)
        payload = json.loads(source)
        if not isinstance(payload, dict) or payload.keys() != {"t"}:
            raise ValueError(f"{file}: expected only key t")
        times = payload["t"]
        if not isinstance(times, list) or len(times) != days * 6:
            raise ValueError(f"{file}: expected six times per day for {days} days")
        if any(type(t) is not int or not 0 <= t < 1440 for t in times):
            raise ValueError(f"{file}: invalid minute of day")
        data = pack(times)
        if unpack(data, days) != times:
            raise ValueError(f"{file}: round-trip mismatch")
        generated[output / (Path(file).stem + ".bin")] = data

    stale = set(output.glob("*.bin")) - generated.keys()
    if stale:
        parser.error(f"unexpected packed files: {sorted(p.name for p in stale)}")
    if not args.check:
        output.mkdir(exist_ok=True)
    for path, data in generated.items():
        if path.is_file() and path.read_bytes() == data:
            continue
        if args.check:
            parser.error(f"missing or outdated: {path.name}")
        path.write_bytes(data)
    packed = sum(map(len, generated.values()))
    print(f"{len(generated)} tables: {original:,} -> {packed:,} bytes "
          f"({1 - packed / original:.2%} saved), all round trips verified")


if __name__ == "__main__":
    main()
