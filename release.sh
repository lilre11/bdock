#!/bin/bash
# Builds the downloads for other PCs, x86-64 and ARM64, into dist/. Run it on x86-64. Needs Docker
# and Blood 0.0.25 in ~/.blood.
#
# It builds inside Debian 12 on purpose: a program built on a new Linux needs that new version's
# C library, and would not start on older ones. BLOOD_CPU=generic does the same for older CPUs.
# The ARM64 one is cross-built, then started once in an emulator. CI runs the tests on real ARM64.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

docker build -q -t bdock-build - <<'DOCKERFILE' >/dev/null
FROM debian:12-slim
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends clang-16 lld-16 libc6-dev ca-certificates git \
    gcc-aarch64-linux-gnu libc6-dev-arm64-cross qemu-user >/dev/null \
 && ln -s /usr/bin/ld.lld-16 /usr/local/bin/ld.lld && ln -s /usr/bin/clang-16 /usr/local/bin/clang
DOCKERFILE

mkdir -p dist
docker run --rm -v "$PWD:/src:ro" -v "$PWD/dist:/dist" -v "$HOME/.blood:/opt/blood:ro" \
    -e BLOOD_CPU=generic -e OWNER="$(id -u):$(id -g)" bdock-build bash -euc '
    mkdir /build && cp /src/*.blood /src/package.lock /build/ && cd /build
    /opt/blood/bin/blood pkg fetch
    /opt/blood/bin/blood test
    /opt/blood/bin/blood build bdock.main -o /dist/bdock-linux-x86_64
    /opt/blood/bin/blood build bdock.main --target linux-arm64 -o /dist/bdock-linux-arm64
    # The version is written in two files, and both have to be right.
    want="bdock $(sed -n "s/^ *version: \"\(.*\)\".*/\1/p" package.blood)"
    [ "$(/dist/bdock-linux-x86_64 --version)" = "$want" ] \
        || { echo "release: main.blood and package.blood name different versions" >&2; exit 1; }
    # No Docker in here, so a working program says that it is not running.
    qemu-aarch64 -L /usr/aarch64-linux-gnu /dist/bdock-linux-arm64 ls 2>&1 | grep -q "Docker is not running" \
        || { echo "release: the ARM64 program does not start" >&2; exit 1; }
    chown "$OWNER" /dist/bdock-linux-*'
# The program contains parts of Blood, so its license notices go with it.
(cd "$HOME/.blood/default" && cat LICENSE THIRD-PARTY-NOTICES.md UNICODE-LICENSE.txt) > dist/THIRD-PARTY-LICENSES.txt
cd dist
sha256sum bdock-linux-x86_64 bdock-linux-arm64 > SHA256SUMS.txt
ls -l bdock-linux-x86_64 bdock-linux-arm64
cat SHA256SUMS.txt
