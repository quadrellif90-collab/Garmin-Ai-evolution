"""Synthetic FIT files: the reader is pinned without a real ride in the repository."""
import tempfile
import unittest
from pathlib import Path

from aicoach.fit import power_stream, read_fit


def make_fit(rows) -> bytes:
    """A minimal FIT: one file_id (skipped), then record messages (power, HR, cadence)."""
    body = bytearray([0x41, 0x00, 0x00])              # definition, local 1, little endian
    body += (0).to_bytes(2, "little")                 # global 0: file_id
    body += bytes([1])                                # one field
    body += bytes([0, 4, 0x86])                       # type, uint32
    body += bytes([0x01]) + (4).to_bytes(4, "little")  # data: file type 4

    record_fields = [(7, 2, 0x84), (3, 1, 0x02), (4, 1, 0x02)]
    body += bytes([0x40, 0x00, 0x00])                 # definition, local 0, little endian
    body += (20).to_bytes(2, "little")                # global 20: record
    body += bytes([len(record_fields)])
    for number, size, base in record_fields:
        body += bytes([number, size, base])
    for power, heart_rate, cadence in rows:
        body += bytes([0x00]) + power.to_bytes(2, "little") + bytes([heart_rate, cadence])

    header = bytes([14, 0x10, 0x00, 0x00])
    header += len(body).to_bytes(4, "little")
    header += b".FIT" + b"\x00\x00"
    return header + bytes(body)


class FitTest(unittest.TestCase):

    def test_reads_the_record_power(self):
        rows = [(250, 120, 90), (260, 121, 91)]
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "ride.fit"
            path.write_bytes(make_fit(rows))
            records = read_fit(path)
        self.assertEqual([r[7] for r in records], [250, 260])
        self.assertEqual([r[3] for r in records], [120, 121])
        self.assertEqual(power_stream(records), [250.0, 260.0])

    def test_rejects_a_file_that_is_not_fit(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "x.fit"
            path.write_bytes(b"\x0e\x10" + b"\x00" * 20)
            with self.assertRaises(ValueError):
                read_fit(path)


if __name__ == "__main__":
    unittest.main()
