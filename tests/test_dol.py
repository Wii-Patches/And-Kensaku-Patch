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
        struct.pack_into(">I", hdr, 0x48, 0x8001cb9c)  # its address
        struct.pack_into(">I", hdr, 0x90, len(code))  # its size
        d = bytes(hdr) + code
        o = build.patch_dol(d)
        self.assertEqual(o[0x104:0x10c], b"\x38\x60\x00\x01\x4e\x80\x00\x20")
        self.assertEqual(build.patch_dol(o), o)
        self.assertEqual(len(o), len(d))
