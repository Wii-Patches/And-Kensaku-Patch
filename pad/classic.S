# Classic Controller support for And-Kensaku (RK3J). tools/build.py injects the code built from this file into main.dol
# (pad/build.sh turns it into tools/pad_blob.py). Linked at 0x80001820; each stub runs the instruction its hook replaced.
#
# Classic bits: Up 1, Left 2, ZR 4, X 8, A 0x10, Y 0x20, B 0x40, ZL 0x80, R 0x200, + 0x400, Home 0x800, - 0x1000, L 0x2000,
#               Down 0x4000, Right 0x8000
# Wii Remote bits: Left 1, Right 2, Down 4, Up 8, + 0x10, 2 0x100, 1 0x200, B 0x400, A 0x800, - 0x1000, Home 0x8000
	.text
	.globl buttons
	.globl pointer

# Hook 1: 0x803ea1a4 in the button reader: kpad r3, extension type r4, Wii Remote buttons r6, Classic buttons r8.
# Replaced instruction: andi. r9, r6, 0x9fff. r9 is free here; r4, r7 and r8 are used afterwards and stay untouched.
buttons:
	cmpwi	r4, 2
	bne	9f
	andi.	r9, r8, 0x0800		# Home
	beq	1f
	ori	r6, r6, 0x8000
1:	andi.	r9, r8, 0x0001		# D-pad up
	beq	1f
	ori	r6, r6, 0x0008
1:	andi.	r9, r8, 0x4000		# down
	beq	1f
	ori	r6, r6, 0x0004
1:	andi.	r9, r8, 0x0002		# left
	beq	1f
	ori	r6, r6, 0x0001
1:	andi.	r9, r8, 0x8000		# right
	beq	1f
	ori	r6, r6, 0x0002
1:	andi.	r9, r8, 0x2090		# A, L, ZL -> A
	beq	1f
	ori	r6, r6, 0x0800
1:	andi.	r9, r8, 0x0244		# B, R, ZR -> B
	beq	1f
	ori	r6, r6, 0x0400
1:	andi.	r9, r8, 0x0008		# X -> 2
	beq	1f
	ori	r6, r6, 0x0100
1:	andi.	r9, r8, 0x0020		# Y -> 1
	beq	1f
	ori	r6, r6, 0x0200
1:	andi.	r9, r8, 0x0400		# +
	beq	1f
	ori	r6, r6, 0x0010
1:	andi.	r9, r8, 0x1000		# -
	beq	9f
	ori	r6, r6, 0x1000
9:	andi.	r9, r6, 0x9fff		# the replaced instruction
	b	buttons_ret

# Hook 2: 0x803eb198 at the start of calc_dpd_variable (kpad r3, pointer valid r4), after its prologue.
# Replaced instruction: stw r0, 0x24(r1). With a Classic Controller attached and no real pointer, the sticks move the cursor.
pointer:
	stw	r0, 0x24(r1)
	cmpwi	r4, 0
	bne	9f
	stw	r3, 0x08(r1)		# a GameCube pad (gcpad.c) moves the cursor first
	stw	r4, 0x0c(r1)
	bl	gc_pointer
	mr	r5, r3
	lwz	r3, 0x08(r1)
	lwz	r4, 0x0c(r1)
	cmpwi	r5, 0
	beq	8f
	lwz	r0, 0x24(r1)		# return from calc_dpd_variable
	mtlr	r0
	addi	r1, r1, 0x20
	blr
8:
	lbz	r5, 0x5c(r3)
	cmpwi	r5, 2
	bne	9f
	lis	r6, consts@ha
	addi	r6, r6, consts@l
	lfs	f4, 0(r6)		# dead zone
	lfs	f5, 4(r6)		# cursor speed, x
	lfs	f6, 8(r6)		# cursor speed, y
	lfs	f7, 12(r6)		# 1.0
	lfs	f8, 16(r6)		# 0.0
	fneg	f9, f7			# -1.0
	lfs	f0, 0x6c(r3)		# left stick + right stick
	lfs	f1, 0x74(r3)
	fadds	f0, f0, f1
	lfs	f1, 0x70(r3)
	lfs	f2, 0x78(r3)
	fadds	f1, f1, f2
	fabs	f2, f0			# inside the dead zone: no movement
	fsubs	f2, f2, f4
	fsel	f0, f2, f0, f8
	fabs	f2, f1
	fsubs	f2, f2, f4
	fsel	f1, f2, f1, f8
	lfs	f2, 0x20(r3)		# x += stick x * speed
	fmadds	f2, f0, f5, f2
	fsubs	f3, f7, f2		# keep -1 <= x <= 1
	fsel	f2, f3, f2, f7
	fadds	f3, f2, f7
	fsel	f2, f3, f2, f9
	stfs	f2, 0x20(r3)
	lfs	f2, 0x24(r3)		# y -= stick y * speed (up is negative)
	fnmsubs	f2, f1, f6, f2
	fsubs	f3, f7, f2
	fsel	f2, f3, f2, f7
	fadds	f3, f2, f7
	fsel	f2, f3, f2, f9
	stfs	f2, 0x24(r3)
	li	r0, 2			# the pointer is valid
	stb	r0, 0x5e(r3)
	lwz	r0, 0x24(r1)		# return from calc_dpd_variable
	mtlr	r0
	addi	r1, r1, 0x20
	blr
9:	b	pointer_ret

	.align	2
consts:
	.float	0.15, 0.022, 0.03, 1.0, 0.0

