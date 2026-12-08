#!/bin/sh
# Assemble classic.S at 0x80001820 and write ../tools/pad_blob.py (needs devkitPPC). Usage: sh pad/build.sh
set -e
GCDEF=${GCDEF:-}
cd "$(dirname "$0")"
D=/opt/devkitpro/devkitPPC/bin
T=$(mktemp -d)
CF="-mcpu=750 -mhard-float -O2 -ffreestanding -fno-pic -msdata=none -fno-zero-initialized-in-bss -fno-jump-tables -Wall"
$D/powerpc-eabi-gcc $CF -Wa,-mregnames -c classic.S -o $T/classic.o
$D/powerpc-eabi-gcc $CF -Wa,-mregnames -c hooks.S -o $T/hooks.o
$D/powerpc-eabi-gcc $CF $GCDEF -c gcpad.c -o $T/gcpad.o
$D/powerpc-eabi-ld -T link.ld -e buttons --defsym buttons_ret=0x803ea1a8 --defsym pointer_ret=0x803eb19c --defsym poll_ret=0x803ec824 --defsym probe_ret=0x80414074 -o $T/c.elf $T/classic.o $T/hooks.o $T/gcpad.o
$D/powerpc-eabi-objcopy -O binary $T/c.elf $T/c.bin
$D/powerpc-eabi-nm $T/c.elf > $T/c.nm
python3 - "$T" <<'P'
import sys, re
t = sys.argv[1]
blob = open(t + "/c.bin", "rb").read()
sym = {m.group(2): int(m.group(1), 16) for m in re.finditer(r"^([0-9a-f]+) \w (\w+)$", open(t + "/c.nm").read(), re.M)}
out = ['"""Classic Controller code injected into main.dol; generated from pad/classic.S by pad/build.sh."""',
       "ADDRESS = 0x80001820", "HOOKS = {  # hooked address: (stub address, instruction the hook replaces)",
       "    0x803EA1A4: (0x%08X, 0x%08X)," % (sym["buttons"], 0x70C99FFF),
       "    0x803EB198: (0x%08X, 0x%08X)," % (sym["pointer"], 0x90010024),
       "    0x803EC820: (0x%08X, 0x%08X)," % (sym["poll_stub"], 0x9421FF10),
       "    0x80414070: (0x%08X, 0x%08X)," % (sym["probe_stub"], 0x9421FFF0), "}",
       "CODE = bytes.fromhex(", ]
h = blob.hex()
out += ['    "%s"' % h[i:i + 96] for i in range(0, len(h), 96)] + [")", ""]
open("../tools/pad_blob.py", "w").write("\n".join(out))
print("wrote", len(blob), "bytes")
P
rm -rf "$T"
