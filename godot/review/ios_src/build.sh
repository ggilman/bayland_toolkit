#!/bin/bash
# Builds the iOS plugin into bin/ios/: bayland_review.{debug,release}.xcframework (device and
# simulator, arm64), the BaylandReview plugin that ios/BaylandReview.gdip names.
#
#   bash ios_src/build.sh [path/to/godot-source]     # default ~/godot-src/4.7.2
#
# The Godot source must be the engine version the games use, with an iOS template built once
# (docs/apple.md in any game), because the headers include generated files. Flags follow
# godotengine/godot-ios-plugins' SConstruct for Godot 4, with Godot 4.7's iOS 15 minimum;
# debug templates are built with
# DEBUG_ENABLED, which changes Object's layout, so the two builds must not be mixed up.
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(dirname "$HERE")"
GODOT_SRC="${1:-$HOME/godot-src/4.7.2}"
OUT="$ROOT/bin/ios"
WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

[ -f "$GODOT_SRC/core/version_generated.gen.h" ] || {
	echo "No generated headers in $GODOT_SRC: build an iOS template there first (see docs/apple.md)." >&2
	exit 1
}

build() { # <target: debug|release> <platform: ios|simulator>
	local target="$1" platform="$2" sdk min defines
	if [ "$platform" = simulator ]; then
		sdk=iphonesimulator; min="-mios-simulator-version-min=15.0"
	else
		sdk=iphoneos; min="-miphoneos-version-min=15.0"
	fi
	if [ "$target" = debug ]; then
		defines="-DNDEBUG -DNS_BLOCK_ASSERTIONS=1 -DDEBUG_ENABLED"
	else
		defines="-DNDEBUG -DNS_BLOCK_ASSERTIONS=1"
	fi
	local dir="$WORK/$target-$platform"
	mkdir -p "$dir"
	xcrun --sdk "$sdk" clang++ -c "$HERE/bayland_review.mm" -o "$dir/bayland_review.o" \
		-arch arm64 "$min" -isysroot "$(xcrun --sdk "$sdk" --show-sdk-path)" \
		-std=gnu++17 -stdlib=libc++ -fobjc-arc -fmodules -fcxx-modules -fblocks \
		-fvisibility=hidden -fno-exceptions -O2 -Wall -Werror=return-type -Wno-ambiguous-macro \
		-DPTRCALL_ENABLED -DNEED_LONG_INT -DLIBYUV_DISABLE_NEON -DIOS_ENABLED -DAPPLE_EMBEDDED_ENABLED \
		-DUNIX_ENABLED -DCOREAUDIO_ENABLED $defines \
		-I"$GODOT_SRC" -I"$GODOT_SRC/platform/ios"
	xcrun libtool -static -o "$dir/libbayland_review.a" "$dir/bayland_review.o"
}

mkdir -p "$OUT"
for target in debug release; do
	build "$target" ios
	build "$target" simulator
	rm -rf "$OUT/bayland_review.$target.xcframework"
	xcodebuild -create-xcframework \
		-library "$WORK/$target-ios/libbayland_review.a" \
		-library "$WORK/$target-simulator/libbayland_review.a" \
		-output "$OUT/bayland_review.$target.xcframework" >/dev/null
done
echo "Built $OUT/bayland_review.{debug,release}.xcframework"
