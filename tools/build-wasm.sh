#!/bin/sh
# Rebuilds protect.wasm from protect_c.source.
#
# Needs zig (https://ziglang.org, 0.17.1 used for the shipped file): its bundled clang and
# wasm-ld do the whole job, no emsdk. Set ZIG=/path/to/zig if it is not on PATH.
# Freestanding on purpose — the reasons are in the protect_c.source header. After a rebuild,
# test/wasmparity.mjs pins the new size and sha256; update those two constants only once
# every equivalence section in that file passes against the new bytes.
set -e
cd "$(dirname "$0")/.."
ZIG="${ZIG:-zig}"
EXPORTS=""
for n in _initialize malloc free seed_random add_canvas_noise should_skip_canvas_noise \
         substitute_text_width substitute_text_metrics add_audio_noise normalize_timing \
         set_locale get_fake_shader_precision; do
    EXPORTS="$EXPORTS -Wl,--export=$n"
done
"$ZIG" cc -x c protect_c.source -target wasm32-freestanding -O2 -s -nostdlib \
    -Wl,--no-entry -Wl,-z,stack-size=65536 \
    -Wl,--initial-memory=16777216 -Wl,--max-memory=2147483648 \
    $EXPORTS -o protect.wasm
wc -c < protect.wasm
(sha256sum protect.wasm 2>/dev/null || shasum -a 256 protect.wasm) | cut -d' ' -f1
