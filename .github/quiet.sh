#!/bin/bash
# Runs one build step with its output kept out of this PUBLIC repo's logs: builds of QuicUI's private code can print
# its source (compiler errors and warnings, test failures, patch conflicts). The log shows only "<name>: ok" or
# "<name>: FAILED (exit N)". On failure the output goes to $RUNNER_TEMP/failed/<name>.log.enc, encrypted to our key
# (.github/ci-log.pub.pem; the private half never leaves our machines), for the workflow's `if: failure()` upload.
# Decrypt: see quicui-core docs/PUBLIC-CI.md. Usage: quiet.sh NAME COMMAND [ARGS...]
set -u
name=$1; shift
dir=${RUNNER_TEMP:-/tmp}/failed; mkdir -p "$dir"
log=$(mktemp)
"$@" > "$log" 2>&1
code=$?
if [ $code -eq 0 ]; then echo "$name: ok"; rm -f "$log"; exit 0; fi
key=$(mktemp)
openssl rand -hex 32 > "$key"
openssl enc -aes-256-cbc -pbkdf2 -pass "file:$key" -in "$log" -out "$dir/$name.log.enc"
openssl pkeyutl -encrypt -pubin -inkey "$(dirname "$0")/ci-log.pub.pem" -pkeyopt rsa_padding_mode:oaep -in "$key" -out "$dir/$name.key.enc"
rm -f "$log" "$key"
echo "$name: FAILED (exit $code); encrypted log: failed/$name.log.enc"
exit $code
