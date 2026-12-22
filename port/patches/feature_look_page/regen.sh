#!/bin/sh
# Compiles look_page.c to look_page.gen.s (the builder needs only the assembler). Run after every change of look_page.c.
# usage: regen.sh [path of mn10300-elf-gcc]
set -e
cd "$(dirname "$0")"
GCC="${1:-../../../../fovea/toolchain/install/bin/mn10300-elf-gcc}"
"$GCC" -std=gnu17 -Os -ffreestanding -mno-mult-bug -fno-common -fno-jump-tables -fno-merge-constants -fno-unwind-tables \
	-fno-asynchronous-unwind-tables -fno-tree-loop-distribute-patterns -Wall -Wextra -Werror \
	-DTEXT=36 -DGRP_SUBPAGE=14 -DPAGE_STATE=0x2A -DSTOCK_FIRST=9 -DROW_HANDLED=1 -DROW_OPEN=4 -S -o look_page.gen.s look_page.c
