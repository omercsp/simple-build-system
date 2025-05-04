#!/usr/bin/env bash
here=$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")
xeet_bin=${XEET:-xeet}
exec "${xeet_bin}" run -c "${here}/test/xeet.yaml" "${@}"
