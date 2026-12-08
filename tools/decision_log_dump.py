"""Convert one or more Godot decision logs to CSV; pip install zstandard."""

import argparse
import csv
import struct
import sys
from collections import Counter
from pathlib import Path


class VariantReader:
    """Decode only the Godot 4 Variant types written by DecisionLog."""

    def __init__(self, data):
        self.data = memoryview(data)
        self.pos = 0

    def take(self, size):
        end = self.pos + size
        if end > len(self.data):
            raise ValueError("truncated Variant")
        value = self.data[self.pos:end]
        self.pos = end
        return value

    def number(self, fmt):
        return struct.unpack("<" + fmt, self.take(struct.calcsize("<" + fmt)))[0]

    def value(self):
        tag = self.number("I")
        kind = tag & 255
        wide = bool(tag & (1 << 16))
        if kind == 0:
            return None
        if kind in (5, 9, 12, 20):
            count = {5: 2, 9: 3, 12: 4, 20: 4}[kind]
            fmt = "d" if wide and kind != 20 else "f"
            return tuple(self.number(fmt) for _ in range(count))
        if kind in (30, 31, 33):
            fmt = {30: "i", 31: "q", 33: "d"}[kind]
            count = self.number("I")
            return [v[0] for v in struct.iter_unpack("<" + fmt, self.take(count * struct.calcsize(fmt)))]
        if kind == 34:
            values = []
            for _ in range(self.number("I")):
                size = self.number("I")
                values.append(bytes(self.take(size)).rstrip(b"\0").decode("utf-8"))
                self.take(-size % 4)
            return values
        if kind == 1:
            return bool(self.number("I"))
        if kind == 2:
            return self.number("q" if wide else "i")
        if kind == 3:
            return self.number("d" if wide else "f")
        if kind in (4, 21, 29):
            size = self.number("I")
            raw = bytes(self.take(size))
            self.take(-size % 4)
            return raw if kind == 29 else raw.decode("utf-8")
        if kind == 27:
            return {self.value(): self.value() for _ in range(self.number("I"))}
        if kind == 28:
            return [self.value() for _ in range(self.number("I"))]
        if kind == 32:
            size = self.number("I")
            return [x[0] for x in struct.iter_unpack("<f", self.take(size * 4))]
        raise ValueError(f"unsupported Variant type {kind}")


def records(stream):
    while prefix := stream.read(4):
        if len(prefix) != 4:
            break
        size = struct.unpack("<I", prefix)[0]
        data = stream.read(size)
        if len(data) != size:
            break  # A server killed mid-write can leave an incomplete final chunk.
        yield VariantReader(data).value()


def chunk_rows(chunk, decompress, path):
    raw = decompress(chunk["data"])
    if len(raw) != chunk["size"]:
        raise ValueError(f"{path}: chunk size mismatch")
    return VariantReader(raw).value()


def dump(paths, output, decompress):
    writer = csv.writer(output, lineterminator="\n")
    names = None
    choices = Counter()
    rows = bots = agree = 0
    for path in paths:
        with path.open("rb") as stream:
            values = records(stream)
            if next(values, None) != "RRDLOG" or next(values, None) != 1:
                raise ValueError(f"{path}: unrecognized decision log")
            header = next(values, None)
            if not isinstance(header, dict) or header.get("format") != 1:
                raise ValueError(f"{path}: invalid header")
            features = header["feature_names"]
            if names is None:
                names = features
                writer.writerow(["match", "t", "team", "champion", "is_bot", "level",
                                 *names, "choice", "inferred_choice"])
            elif names != features:
                raise ValueError(f"{path}: features differ from previous match")
            for chunk in values:
                if "result" in chunk:
                    continue
                for row in chunk_rows(chunk, decompress, path):
                    t, team, champion, bot, level, vector, choice = row[:7]
                    if len(vector) != len(names) or len(row) != 7 + int(bot):
                        raise ValueError(f"{path}: invalid row")
                    inferred = row[7] if bot else ""
                    writer.writerow([path.name, t, team, champion, int(bot), level,
                                     *vector, choice, inferred])
                    choices[choice] += 1
                    rows += 1
                    bots += int(bot)
                    agree += int(bot and choice == inferred)
    print(f"rows={rows} matches={len(paths)} humans={rows-bots} bots={bots} "
          f"bot_agreement={agree}/{bots} rows_per_choice="
          + ",".join(f"{k}={choices[k]}" for k in range(7)), file=sys.stderr)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", type=Path, nargs="+")
    parser.add_argument("-o", "--output", type=Path, help="CSV output (default stdout)")
    args = parser.parse_args()
    try:
        from compression.zstd import decompress
    except ImportError:
        try:
            import zstandard
        except ImportError:
            parser.exit(1, "Install zstandard with: python -m pip install zstandard\n")
        decompress = zstandard.ZstdDecompressor().decompress
    if args.output:
        if args.output.resolve() in [path.resolve() for path in args.logs]:
            parser.error("output must differ from input logs")
        with args.output.open("w", encoding="utf-8", newline="") as output:
            dump(args.logs, output, decompress)
    else:
        dump(args.logs, sys.stdout, decompress)


if __name__ == "__main__":
    main()
