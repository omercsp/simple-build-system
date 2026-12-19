#!/usr/bin/env bash
set -euo pipefail

here=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
cd "${here}"

# Verify parallel build ordering in a single streaming POSIX awk pass.
#
# Build layers in Makefile:
#   pre_order{0,1} -> before_unordered -> unordered{0,1,2} -> after_unordered -> post_order{0,1}
#
# Within one parallel layer (e.g. unordered0..2), peer modules may start and
# finish in any relative order (e.g. unordered0 can finish before unordered2
# starts). Across layers, however, every module in the current layer must
# finish before any module in the next layer starts.
#
# Replacing digits with 'X' maps peers of a parallel layer to the same layer
# name (e.g. unorderedX). The awk state machine then tracks:
#   cur      - normalized name of the currently active layer
#   active   - count of modules in 'cur' that started and have not yet finished
#   starts   - total 'Starting' events seen in the current contiguous 'cur' run
#   finishes - total 'Finished' events seen in the current contiguous 'cur' run
#   failed   - set on fatal error so END does not flush partial output
make -j | awk '
# Write diagnostics to stderr using standard POSIX awk redirection (avoiding
# the non-POSIX "/dev/stderr" special filename). Calling exit jumps to END in
# POSIX awk, so record "failed = 1" to suppress END processing.
function fail(msg) {
	print msg | "cat >&2"
	close("cat >&2")
	failed = 1
	exit 1
}

# Emit the completed contiguous run for "cur" in canonical order (all Starting
# lines followed by all Finished lines) so intra-layer interleaving produces
# deterministic output while preserving the sequence of layers.
function flush(i) {
	if (cur == "")
		return
	for (i = 0; i < starts; i++)
		print "Starting " cur
	for (i = 0; i < finishes; i++)
		print "Finished " cur
	starts = 0
	finishes = 0
}

# Ignore SBS parse-time build title lines ("Building <module>").
/^Building / {
	next
}

# Every remaining line must be "Starting <module>" or "Finished <module>".
NF != 2 || ($1 != "Starting" && $1 != "Finished") {
	fail("Unexpected line: " $0)
}

{
	# Collapse peer indices within a parallel layer (e.g. unordered2 -> unorderedX).
	mod = $2
	gsub(/[0-9]/, "X", mod)

	# Transitioning to a different layer is only valid once every started
	# module in the current layer has finished (active == 0). If another
	# layer leaked across the barrier early, either active != 0 here or the
	# split layer will emit two separate blocks and fail the expected diff.
	if (mod != cur) {
		if (active != 0)
			fail("Layer " cur " did not finish before " mod " started")
		flush()
		cur = mod
	}

	if ($1 == "Starting") {
		active++
		starts++
	} else {
		if (--active < 0)
			fail("Finished before Starting for " mod)
		finishes++
	}
}

END {
	if (failed)
		exit 1
	# Reject truncated runs where no lines were read or modules never finished.
	if (cur == "")
		fail("No module ordering lines were produced")
	if (active != 0)
		fail("Layer " cur " had unfinished modules")
	flush()
}
'
