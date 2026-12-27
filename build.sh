#!/bin/bash
# Tests bdock, builds it from source and installs it into ~/.local/bin.
# Needs Blood 0.0.25 (https://github.com/anomalyco/blood) and: sudo apt install clang lld
set -euo pipefail
export PATH="$HOME/.blood/bin:$PATH"
cd "$(dirname "$(readlink -f "$0")")"
blood pkg fetch
blood test
mkdir -p dist
blood build bdock.main -o dist/bdock
install -D -m 755 dist/bdock "$HOME/.local/bin/bdock"
echo "Installed ~/.local/bin/bdock"
