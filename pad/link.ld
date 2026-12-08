SECTIONS {
	. = 0x80001820;
	.blob : { *(.text*) *(.rodata*) *(.sdata2*) *(.data*) *(.sdata*) *(.bss*) *(.sbss*) *(COMMON) . = ALIGN(32); }
}
