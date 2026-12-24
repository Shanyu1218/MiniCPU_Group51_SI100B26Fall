#!/bin/sh
set -eu
cd "$(dirname "$0")"
uv run --no-project --python 3.12 verify.py "$@"
