/* GameCube pad support for And-Kensaku (RK3J): the pad plays as player 1 when no Wii Remote is connected for it.
 *
 * The game only knows Wii Remotes (KPAD). So the pad is read straight from the Serial Interface and shown to KPAD as a
 * Classic Controller: gc_poll queues two Classic Controller samples before KPADRead looks at them, gc_probe tells the
 * game a controller is there, and gc_pointer moves the cursor with the sticks. The Classic button hook in classic.S
 * then does the rest. Layout facts (found in main.dol): player n's KPAD block is 0x8067E740 + n * 0x578, its sample
 * ring has 16 entries of 0x38 bytes at +0x13C (write index +0x13A, count +0x13B), WPAD's connection state is at
 * *(0x8068A930 + n * 4) + 0x8BC (-1: no controller).
 */
typedef unsigned char u8;
typedef unsigned short u16;
typedef unsigned int u32;
typedef signed short s16;

#define SI            ((volatile u32 *)0xCD006400)
#define KPAD0         ((u8 *)0x8067E740)
#define WPAD_PTRS     ((u32 *)0x8068A930)

/* GameCube pad response bits (INBUFH) */
#define GC_ERR        0x80000000u
#define GC_USE_ORIGIN 0x00800000u

static struct {
    u32 h, l;          /* last response */
    u8 valid;          /* a pad answered in the last poll */
    u8 hold;           /* polls left before an unplugged pad is forgotten */
    u8 ox, oy, cx, cy; /* stick centres, taken when the pad appears */
} gc;

static int no_wii_remote(int chan)
{
#ifdef GC_FORCE
    return 1;
#endif
    u32 w = WPAD_PTRS[chan];
    return w && *(int *)(w + 0x8BC) == -1;
}

/* Turn on the console's automatic polling of port 1 and read what it saw. */
static void read_pad(void)
{
    u32 sr, poll;
    SI[0] = 0x00400300; /* poll command for port 1 (OUTBUF) */
    sr = SI[0x38 / 4];
    SI[0x38 / 4] = (sr & 0x0F0F0F0Fu) | 0x80000000u; /* ack errors, latch OUTBUF */
    poll = SI[0x30 / 4];
    poll |= 0x88;                                 /* port 1: poll, copy at vblank */
    if (!(poll & 0xFF00)) poll |= 0x100;          /* one poll per frame */
    if (!(poll & 0x03FF0000)) poll |= 0x00080000; /* eight lines between polls */
    SI[0x30 / 4] = poll;
    {
        u32 h = SI[1], l = SI[2];
        if (!(h & GC_ERR) && (h & GC_USE_ORIGIN)) {
            if (!gc.valid) {
                gc.ox = h >> 8;
                gc.oy = h;
                gc.cx = l >> 24;
                gc.cy = l >> 16;
            }
            gc.h = h;
            gc.l = l;
            gc.valid = 1;
            gc.hold = 30;
        } else if (gc.valid && --gc.hold == 0) {
            gc.valid = 0;
            gc.h = gc.l = 0;
        }
    }
}

static u16 classic_buttons(void)
{
    u32 h = gc.h, b = 0;
    if (h & 0x01000000) b |= 0x0010; /* A */
    if (h & 0x02000000) b |= 0x0040; /* B */
    if (h & 0x04000000) b |= 0x0008; /* X */
    if (h & 0x08000000) b |= 0x0020; /* Y */
    if (h & 0x10000000) b |= 0x0400; /* Start -> + */
    if (h & 0x00100000) b |= 0x0800; /* Z -> HOME menu */
    if (h & 0x00200000) b |= 0x0200; /* R */
    if (h & 0x00400000) b |= 0x2000; /* L */
    if (h & 0x00010000) b |= 0x0002; /* D-pad left */
    if (h & 0x00020000) b |= 0x8000; /* right */
    if (h & 0x00040000) b |= 0x4000; /* down */
    if (h & 0x00080000) b |= 0x0001; /* up */
    return b;
}

static s16 stick(u32 now, u8 centre)
{
    int v = ((int)(now & 0xFF) - centre) * 3;
    return v > 308 ? 308 : v < -308 ? -308 : v;
}

static u8 *ring_slot(u8 *k, u32 i)
{
    return i < 16 ? k + 0x13C + i * 0x38 : (u8 *)*(u32 *)(k + 0x4BC) + (i - 16) * 0x38;
}

#ifdef GC_DEBUG
static void dbg(void)
{
    static u32 n;
    u32 w = WPAD_PTRS[0];
    if (n++ % 120) return;
    ((void (*)(const char *, ...))0x803f8320)("GCDBG poll=%08x sr=%08x h=%08x l=%08x valid=%d wpad=%08x st=%d cnt=%d\n",
                                              SI[0x30 / 4], SI[0x38 / 4], SI[1], SI[2], gc.valid, w,
                                              w ? *(int *)(w + 0x8BC) : 7, KPAD0[0x13B]);
}
#else
#define dbg()
#endif

/* Called when KPADRead starts, with the player number. */
void gc_poll(int chan)
{
    u8 *k = KPAD0;
    u32 size, i;
    int n;
    if (chan != 0) return;
    read_pad();
#ifdef GC_RAW
    gc.h = SI[1] & 0x1FFFFFFF;
    gc.l = SI[2];
    gc.valid = 1;
    gc.hold = 30;
    gc.ox = gc.oy = gc.cx = gc.cy = 0x80;
#endif
#ifdef GC_FORCE
    gc.h = 0x03800000;
    gc.l = 0x80808080;
    gc.valid = 1;
    gc.hold = 30;
    gc.ox = gc.oy = gc.cx = gc.cy = 0x80;
#endif
    dbg();
    if (!gc.valid || !no_wii_remote(0) || k[0x13B] >= 2) return;
    size = 16 + *(u32 *)(k + 0x4C0);
    i = k[0x13A] % size;
    for (n = 0; n < 2; n++) {
        u8 *s = ring_slot(k, i);
        int j;
        for (j = 0; j < 0x38; j++)
            s[j] = 0;
        s[0x28] = 2; /* extension: Classic Controller */
        *(u16 *)(s + 0x2A) = classic_buttons();
        *(s16 *)(s + 0x2C) = stick(gc.h >> 8, gc.ox);
        *(s16 *)(s + 0x2E) = stick(gc.h, gc.oy);
        *(s16 *)(s + 0x30) = stick(gc.l >> 24, gc.cx);
        *(s16 *)(s + 0x32) = stick(gc.l >> 16, gc.cy);
        s[0x36] = 8; /* data format */
        i = (i + 1) % size;
    }
    k[0x13A] = i;
    k[0x13B] = 2;
}

/* Called at the start of WPADProbe(chan, &type); nonzero means "answer with success, a Classic Controller". */
int gc_probe(int chan, int *type)
{
    if (chan != 0) return 0;
    read_pad(); /* KPADRead only runs once this says a controller is there */
    if (!gc.valid || !no_wii_remote(0)) return 0;
    if (type) *type = 2;
    return 1;
}

/* Called from calc_dpd_variable with the player's KPAD block while no Wii Remote points at the screen:
 * the pad's sticks move the cursor. Returns nonzero when it did. */
int gc_pointer(u8 *k)
{
    float *pos = (float *)(k + 0x20);
    int dx, dy, i;
    float v;
    if (k != KPAD0 || !gc.valid || !no_wii_remote(0)) return 0;
    dx = ((int)(gc.h >> 8 & 0xFF) - gc.ox) + ((int)(gc.l >> 24) - gc.cx);
    dy = ((int)(gc.h & 0xFF) - gc.oy) + ((int)(gc.l >> 16 & 0xFF) - gc.cy);
    if (dx > -12 && dx < 12) dx = 0;
    if (dy > -12 && dy < 12) dy = 0;
    for (i = 0; i < 2; i++) {
        v = pos[i] + (float)(i ? -dy : dx) * (i ? 0.03f / 80 : 0.022f / 80);
        pos[i] = v > 1.0f ? 1.0f : v < -1.0f ? -1.0f : v;
    }
    k[0x5E] = 2; /* the pointer is valid */
    return 1;
}
