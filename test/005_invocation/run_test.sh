#!/usr/bin/env bash
set -euo pipefail

here=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
flav=${MODULE_FLAV:-dbg}
prog="${here}/obj/${flav}/$(basename "${here}")"

export LD_LIBRARY_PATH="${here}/lib/${flav}"

_cleanup()
{
	rm -f "${here}/Makefile"
}

_clean_build()
{
	rm -rf "${here:?}/obj" "${here:?}/lib" "${here:?}/sharedlib/obj"
}

_run()
{
	local extra_args=${1:-}
	local print_suffix=${2:-}
	local make_cmd=(make --no-print-directory)
	local parsed_args=()

	if [[ -n ${extra_args} ]]; then
		read -ra parsed_args <<< "${extra_args}"
		make_cmd+=("${parsed_args[@]}")
	fi

	_clean_build
	"${make_cmd[@]}" > /dev/null
	"${prog}" "Sanity ${print_suffix}"

	_clean_build
	"${make_cmd[@]}" -C . > /dev/null
	"${prog}" "In project, but with -C ${print_suffix}"

	cd "${here}/.."
	_clean_build
	"${make_cmd[@]}" -C "${here}" > /dev/null
	"${prog}" "One directory out ${print_suffix}"

	cd "${here}/../.."
	_clean_build
	"${make_cmd[@]}" -C "${here}" > /dev/null
	"${prog}" "Two directories out ${print_suffix}"

	cd "${here}/sharedlib"
	_clean_build
	"${make_cmd[@]}" -C "${here}" > /dev/null
	"${prog}" "One directory in ${print_suffix}"
}

trap _cleanup EXIT

# Test 'make -C'
cd "${here}"
cp Makefile.base Makefile
_run

# Test 'make -C -f'
cd "${here}"
rm Makefile
_run "-f Makefile.base" "(using -f)"
