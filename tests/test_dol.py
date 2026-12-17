"""patch_dol turns https:// into http:// without moving anything."""

import os
import sys
import unittest

sys.path.insert(0, os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "tools"))
import build


class Dol(unittest.TestCase):
    def test_https(self):
        d = b"\0\0https://a.b/c\0\0\0\0x\0https://\0\0\0\0"
        o = build.patch_dol(d)
        self.assertEqual(o, b"\0\0http://a.b/c\0\0\0\0\0x\0http://\0\0\0\0\0")
        self.assertEqual(len(o), len(d))
        self.assertEqual(build.patch_dol(o), o)

    def test_number_style(self):
        import struct

        code = b"\x4e\x80\x00\x20" + b"\x38\x60\x00\x00\x4e\x80\x00\x20"
        hdr = bytearray(0x100)
        struct.pack_into(">I", hdr, 0, 0x100)  # text section 0: file offset 0x100
        struct.pack_into(">I", hdr, 0x48, 0x8001CB9C)  # its address
        struct.pack_into(">I", hdr, 0x90, len(code))  # its size
        d = bytes(hdr) + code
        o = build.patch_dol(d)
        self.assertEqual(o[0x104:0x10C], b"\x38\x60\x00\x01\x4e\x80\x00\x20")
        self.assertEqual(build.patch_dol(o), o)
        self.assertEqual(len(o), len(d))

    def test_pad(self):
        import struct

        orig = 0x70C99FFF
        hdr = bytearray(0x100)
        struct.pack_into(">I", hdr, 0, 0x100)  # text section 0 at file offset 0x100, address 0x80004000, 0x40 bytes
        struct.pack_into(">I", hdr, 0x48, 0x80004000)
        struct.pack_into(">I", hdr, 0x90, 0x40)
        d = bytes(hdr) + struct.pack(">I", orig) + b"\0" * 0x3C
        saved = build.pad_blob.HOOKS
        build.pad_blob.HOOKS = {0x80004000: (build.pad_blob.ADDRESS, orig)}
        try:
            o = build.inject_pad(d)
            self.assertEqual(build.inject_pad(o), o)  # patching twice changes nothing
        finally:
            build.pad_blob.HOOKS = saved
        self.assertEqual(
            struct.unpack(">I", o[0x100:0x104])[0], 0x48000000 | ((build.pad_blob.ADDRESS - 0x80004000) & 0x3FFFFFC)
        )
        slot = next(k for k in range(1, 7) if struct.unpack_from(">I", o, 0x90 + 4 * k)[0])
        self.assertEqual(struct.unpack_from(">I", o, 0x48 + 4 * slot)[0], build.pad_blob.ADDRESS)
        at = struct.unpack_from(">I", o, 4 * slot)[0]
        self.assertEqual(o[at : at + len(build.pad_blob.CODE)], build.pad_blob.CODE)
