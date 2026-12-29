#!/bin/sh
# Installs Clip or updates it. "Check for Updates…" in Clip runs its own copy of this file, and shows the
# last line when it fails.
#   sh install.sh                     the newest release
#   sh install.sh Clip.zip            this file instead
#   sh install.sh --check Clip.zip    only checks that this file can be installed
set -eu

id=io.github.dmh.clip
# Only for `curl`: macOS blocks the app when a browser downloads it, because Apple hasn't checked it. That
# check needs a paid account (99 USD a year).
newest=https://github.com/dmh/clip/releases/latest/download/Clip.zip
# The certificate that signs every release. With another one, or another ID, macOS takes Clip for a new app:
# everyone has to allow it again, and "Check for Updates…" in the versions before refuses it.
signature="identifier \"$id\" and certificate leaf = H\"1d51c02bb7cb25e2f1871c694a21b07638c3477d\""

fail() {
	echo "$1" >&2
	exit 1
}

# A value from the Info.plist of an app; empty when there is none.
info() {
	plutil -extract "$2" raw "$1/Contents/Info.plist" 2>/dev/null || true
}

is_signed() {
	codesign --verify --strict -R="$signature" "$1" 2>/dev/null
}

main() {
	only_check=
	if [ "${1:-}" = --check ]; then
		only_check=yes
		shift
	fi
	zip=${1:-}

	[ "$(sysctl -n hw.optional.arm64 2>/dev/null)" = 1 ] || fail "Clip needs a Mac with Apple silicon."

	work=$(mktemp -d)
	trap 'rm -rf "$work" 2>/dev/null || true' EXIT

	if [ -z "$zip" ]; then
		echo "Downloading Clip…"
		zip=$work/Clip.zip
		curl -fsSL --proto '=https' -o "$zip" "$newest" ||
			fail "Clip can't be downloaded. Check your internet connection and try again."
	fi
	ditto -x -k "$zip" "$work/new" || fail "This file can't be opened: $zip"
	new=$work/new/Clip.app
	is_signed "$new" ||
		fail "This Clip isn't signed by its author, so it isn't installed. Look for news at https://github.com/dmh/clip."
	[ -z "$only_check" ] || exit 0

	version=$(info "$new" CFBundleShortVersionString)
	needs=$(info "$new" LSMinimumSystemVersion)
	has=$(sw_vers -productVersion)
	[ "$(printf '%s\n' "$needs" "$has" | sort -V | head -n 1)" = "$needs" ] ||
		fail "Clip $version needs macOS $needs or later. This Mac has macOS $has."

	app=$HOME/Applications/Clip.app
	# Moved by hand: a second copy next to it would only confuse. $CLIP_APP is the Clip that runs this script.
	# Left as is: the Clip of another user can't be replaced. This user gets a new one, and it quits the other one.
	for moved in /Applications/Clip.app "${CLIP_APP:-}"; do
		if [ "$(info "$moved" CFBundleIdentifier)" = "$id" ] && [ -w "$moved" ] && [ -w "$(dirname "$moved")" ]; then
			app=$moved
		fi
	done
	options=
	if [ -e "$app" ]; then
		# Left as is: a Clip built before the first release (ID local.clip) stops here too. It was never released.
		[ "$(info "$app" CFBundleIdentifier)" = "$id" ] ||
			fail "Another app has this place: $app. Quit it, move it away and try again."
		if ! is_signed "$app"; then
			# System Settings would show the old one as allowed, and still not let the new one in.
			tccutil reset Accessibility "$id" >/dev/null 2>&1 || true
			tccutil reset AccessibilityPerTarget "$id" >/dev/null 2>&1 || true
		fi
		mv "$app" "$work/old.app" ||
			fail "macOS doesn't let this app replace Clip. Allow it in System Settings, under Privacy & Security, App Management."
	else
		mkdir -p "$(dirname "$app")"
		options=--start-at-login
	fi
	if ! mv "$new" "$app"; then
		[ ! -e "$work/old.app" ] || mv "$work/old.app" "$app"
		fail "Clip can't be put in this place: $app"
	fi

	# The old Clip quits only now: until here, it can still show why the update failed.
	# -a: when Clip runs this script, it is an ancestor, and pkill leaves those out.
	# sed: pkill takes a pattern, and a folder can have a name like "Tools (old)".
	old="^$(printf '%s' "$app" | sed 's/[][\.*^$()+?{}|]/\\&/g')/Contents/MacOS/Clip"
	pkill -a -f "$old" || true
	for _ in 1 2 3 4 5 6 7 8 9 10; do
		pgrep -a -f "$old" >/dev/null || break
		sleep 0.3
	done
	# -n: for a moment macOS still takes the old Clip for running, and then a plain `open` often fails.
	open -n "$app" --args $options || fail "Clip $version is installed, but it didn't start. Open it: $app"
	echo "Clip $version is installed and running: its icon is in the menu bar."
}

# The last line, so that half a download does nothing.
main "$@"
