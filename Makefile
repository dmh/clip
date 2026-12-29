APP := build/Clip.app
DEV := build/Clip Dev.app
ID := $(shell plutil -extract CFBundleIdentifier raw Info.plist)
SRC := $(wildcard Sources/*/*.swift)
RES := Resources/AppIcon.icns Resources/MenuIcon.svg install.sh
# Without Xcode, `swift test` doesn't find the Swift Testing macros by itself.
TESTING := /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing

# macOS ties the permissions to the signature, so they stay after an update only when every release has the
# same certificate. It is shared by several apps and made outside this project. `CERT=-` builds without it.
# Releases are built on the author's Mac, so that GitHub never has the private key.
CERT := dmh apps

# Turns off make's own rules: with them, `make install` would make a file `install` out of install.sh.
.SUFFIXES:

.PHONY: build unsigned check-certificate dev dist preview icon test log clean

build: unsigned
	$(sign)

unsigned: check-certificate build/Clip
	rm -rf $(APP)
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp Info.plist $(APP)/Contents/
	cp $(RES) $(APP)/Contents/Resources/
	cp build/Clip $(APP)/Contents/MacOS/

check-certificate:
	@[ "$(CERT)" = "-" ] || security find-identity -p codesigning | grep -qF '"$(CERT)"' || { \
		echo 'Error: the certificate "$(CERT)" with its private key is not in your keychain.'; \
		echo 'Import it. Without it, you can only build Clip Dev: make dev CERT=-'; \
		exit 1; }

# `strip` takes out the debug data: it has the names of local folders, and `dist` makes this program public.
build/Clip: $(SRC) Package.swift
	swift build -c release --product Clip
	mkdir -p build
	strip -S -o $@ "$$(swift build -c release --show-bin-path)/Clip"

# `--options runtime` is the hardened runtime. Without it, any program can start Clip with its own code inside,
# and macOS lets that code control the apps that the user allowed for Clip.
define sign
	codesign --force --options runtime --sign "$(CERT)" $(APP) || { \
		echo 'Error: not signed. When macOS asks if codesign may use the key, click "Always Allow".'; \
		exit 1; }
endef

# The same program as a second app: with its own ID, macOS gives it its own permissions and settings.
# `tccutil`: with another signature than the build before (always so with `CERT=-`), this is another app to
# macOS, but System Settings still shows the old one as allowed. Without that entry, the app asks again. The
# second one holds the single apps the user chose (macOS 27.3 and later).
# `open -n`: for a moment macOS still takes the old one for running, and then a plain `open` often fails.
dev: unsigned build/dev.icns
	mv $(APP)/Contents/MacOS/Clip "$(APP)/Contents/MacOS/Clip Dev"
	cp build/dev.icns $(APP)/Contents/Resources/AppIcon.icns
	plutil -replace CFBundleExecutable -string "Clip Dev" $(APP)/Contents/Info.plist
	plutil -replace CFBundleName -string "Clip Dev" $(APP)/Contents/Info.plist
	plutil -replace CFBundleIdentifier -string $(ID).dev $(APP)/Contents/Info.plist
	$(sign)
	pkill -x "Clip Dev" || true
	if [ -d "$(DEV)" ] && [ "$$(codesign -d -r- $(APP) 2>/dev/null)" != "$$(codesign -d -r- "$(DEV)" 2>/dev/null)" ]; then \
		tccutil reset Accessibility $(ID).dev || true; \
		tccutil reset AccessibilityPerTarget $(ID).dev || true; \
	fi
	rm -rf "$(DEV)"
	mv $(APP) "$(DEV)"
	open -n "$(DEV)"

# The app icon in orange.
build/dev.icns: Resources/AppIcon.svg
	mkdir -p build
	sed -e 's/#7377F7/#FFB457/' -e 's/#3E3FC2/#E2601B/' $< > build/dev.svg
	sips -s format icns -Z 512 build/dev.svg --out $@

# The download of a release. Without a version in its name, `releases/latest/download/Clip.zip` is always the
# newest one. Without `--norsrc`, `unzip` puts `._` files in the app, and they break its signature.
# There is no `make install`, so that a local build never replaces the released Clip by accident. To try this
# zip before the release: `sh install.sh dist/Clip.zip`.
dist: build
	mkdir -p dist
	ditto -c -k --norsrc --keepParent $(APP) dist/Clip.zip
	sh install.sh --check dist/Clip.zip || { \
		echo 'Error: nobody could install this zip. install.sh wants the certificate in its `signature` line.'; \
		exit 1; }

# The README pictures, with the default blue accent color. Don't click while it runs: it opens the menu.
preview:
	sips -s format png -Z 256 Resources/AppIcon.svg --out docs/icon.png
	swift build --product Clip
	"$$(swift build --show-bin-path)/Clip" --preview docs -AppleAccentColor 4

# After a change to AppIcon.svg.
icon:
	mkdir -p build/AppIcon.iconset
	for size in 16 32 128 256 512; do \
		sips -s format png -Z $$size Resources/AppIcon.svg \
			--out build/AppIcon.iconset/icon_$${size}x$${size}.png; \
		sips -s format png -Z $$((size * 2)) Resources/AppIcon.svg \
			--out build/AppIcon.iconset/icon_$${size}x$${size}@2x.png; \
	done
	iconutil --convert icns --output Resources/AppIcon.icns build/AppIcon.iconset

test:
	swift test -Xswiftc -plugin-path -Xswiftc $(TESTING)

log:
	/usr/bin/log show --last 15m --info --style compact --predicate 'subsystem BEGINSWITH "$(ID)"'

clean:
	rm -rf build .build dist
