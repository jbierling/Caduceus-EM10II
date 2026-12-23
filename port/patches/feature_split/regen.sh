#!/bin/sh
# Compiles split.c to split.gen.s (the builder needs only the assembler). Run after every change of split.c.
# usage: regen.sh [path of mn10300-elf-gcc]
set -e
cd "$(dirname "$0")"
GCC="${1:-../../../../fovea/toolchain/install/bin/mn10300-elf-gcc}"
python3 ../feature_lens_info/layout.py > layout.h
"$GCC" -std=gnu17 -Os -ffreestanding -mno-mult-bug -fno-common -fno-jump-tables -fno-merge-constants -fno-unwind-tables \
	-fno-asynchronous-unwind-tables -fno-tree-loop-distribute-patterns -Wall -Wextra -Werror \
	-include layout.h -S -o split.gen.s split.c
