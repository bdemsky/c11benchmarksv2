#!/bin/bash
# The image has no python3-venv/ensurepip: pre-create YB's build venv by hand.
# Usage (inside container): mkvenv.sh <venv-dir>
set -e
python3 -m venv --without-pip --system-site-packages "$1"
"$1/bin/python" -m pip install -q --ignore-installed pip
"$1/bin/pip" install -q -r /home/bdemsky/mc/benchmarks/src/yugabyte/requirements_frozen.txt
