#!/bin/sh
# Compiles play_name.c to play_name.gen.s (the builder needs only the assembler). Run after every change of play_name.c.
# usage: regen.sh [path of mn10300-elf-gcc]
set -e
cd "$(dirname "$0")"
GCC="${1:-../../../../fovea/toolchain/install/bin/mn10300-elf-gcc}"
"$GCC" -std=gnu17 -Os -ffreestanding -mno-mult-bug -fno-common -fno-jump-tables -fno-merge-constants -fno-unwind-tables \
	-fno-asynchronous-unwind-tables -fno-tree-loop-distribute-patterns -Wall -Wextra -Werror \
	-S -o play_name.gen.s play_name.c
