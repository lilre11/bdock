#!/bin/bash
# Builds the download for other PCs into dist/. Needs Docker and Blood 0.0.25 in ~/.blood.
#
# It builds inside Debian 12 on purpose: a program built on a new Linux needs that new version's
# C library, and would not start on older ones. BLOOD_CPU=generic does the same for older CPUs.
set -euo pipefail
cd "$(dirname "$(readlink -f "$0")")"

docker build -q -t bdock-build - <<'DOCKERFILE' >/dev/null
FROM debian:12-slim
RUN apt-get update -qq && apt-get install -y -qq --no-install-recommends clang-16 lld-16 libc6-dev ca-certificates git >/dev/null \
 && ln -s /usr/bin/ld.lld-16 /usr/local/bin/ld.lld && ln -s /usr/bin/clang-16 /usr/local/bin/clang
DOCKERFILE

mkdir -p dist
docker run --rm -v "$PWD:/src:ro" -v "$PWD/dist:/dist" -v "$HOME/.blood:/opt/blood:ro" \
    -e BLOOD_CPU=generic -e OWNER="$(id -u):$(id -g)" bdock-build bash -euc '
    mkdir /build && cp /src/*.blood /src/package.lock /build/ && cd /build
    /opt/blood/bin/blood pkg fetch
    /opt/blood/bin/blood test
    /opt/blood/bin/blood build bdock.main -o /dist/bdock-linux-x86_64
    chown "$OWNER" /dist/bdock-linux-x86_64'
# The program contains parts of Blood, so its license notices go with it.
(cd "$HOME/.blood/default" && cat LICENSE THIRD-PARTY-NOTICES.md UNICODE-LICENSE.txt) > dist/THIRD-PARTY-LICENSES.txt
cd dist
sha256sum bdock-linux-x86_64 > SHA256SUMS.txt
ls -l bdock-linux-x86_64
cat SHA256SUMS.txt
