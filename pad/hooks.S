# Entry stubs for the GameCube pad code in gcpad.c. Each saves the argument registers, calls C, restores, runs the
# instruction its hook replaced and jumps back. Hooked at function starts, where only r3-r10 and LR are live.
	.text
	.globl poll_stub
	.globl probe_stub

	.macro SAVE
	stwu	r1, -0x40(r1)
	mflr	r0
	stw	r0, 0x44(r1)
	stw	r3, 0x08(r1)
	stw	r4, 0x0c(r1)
	stw	r5, 0x10(r1)
	stw	r6, 0x14(r1)
	stw	r7, 0x18(r1)
	stw	r8, 0x1c(r1)
	stw	r9, 0x20(r1)
	stw	r10, 0x24(r1)
	.endm

	.macro RESTORE
	lwz	r3, 0x08(r1)
	lwz	r4, 0x0c(r1)
	lwz	r5, 0x10(r1)
	lwz	r6, 0x14(r1)
	lwz	r7, 0x18(r1)
	lwz	r8, 0x1c(r1)
	lwz	r9, 0x20(r1)
	lwz	r10, 0x24(r1)
	lwz	r0, 0x44(r1)
	mtlr	r0
	addi	r1, r1, 0x40
	.endm

# KPADRead(chan, ...): replaced instruction stwu r1, -0xf0(r1) at 0x803ec820
poll_stub:
	SAVE
	bl	gc_poll
	RESTORE
	stwu	r1, -0xf0(r1)
	b	poll_ret

# WPADProbe(chan, &type): replaced instruction stwu r1, -0x10(r1) at 0x80414070
probe_stub:
	SAVE
	bl	gc_probe
	mr	r11, r3
	RESTORE
	cmpwi	r11, 0
	beq	1f
	li	r3, 0			# a pad is there: answer "ok"
	blr
1:	stwu	r1, -0x10(r1)
	b	probe_ret

	.globl gc_pointer_call
