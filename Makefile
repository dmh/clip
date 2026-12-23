APP := build/Clip.app
BIN := $(APP)/Contents/MacOS/Clip
SRC := $(wildcard Sources/*/*.swift)
RES := Resources/AppIcon.icns Resources/MenuIcon.svg
# Without Xcode, `swift test` doesn't find the Swift Testing macros by itself.
TESTING := /Library/Developer/CommandLineTools/usr/lib/swift/host/plugins/testing

.PHONY: build run install preview icon test log clean

build: $(BIN)

$(BIN): $(SRC) $(RES) Package.swift Info.plist
	swift build -c release --product Clip
	mkdir -p $(APP)/Contents/MacOS $(APP)/Contents/Resources
	cp Info.plist $(APP)/Contents/Info.plist
	cp $(RES) $(APP)/Contents/Resources/
	cp "$$(swift build -c release --show-bin-path)/Clip" $(BIN)
	codesign --force --sign - $(APP)
	touch build/changed

# A changed build is a new app to macOS, but System Settings still shows the old one as allowed.
# `tccutil` removes that entry, so the app asks again.
define ask-again
	if [ -e build/changed ]; then tccutil reset Accessibility local.clip || true; rm build/changed; fi
endef

run: build
	pkill -x Clip || true
	$(ask-again)
	open $(APP)

install: build
	pkill -x Clip || true
	$(ask-again)
	rm -rf ~/Applications/Clip.app
	mkdir -p ~/Applications
	cp -R $(APP) ~/Applications/
	open ~/Applications/Clip.app --args --start-at-login

# The README pictures, with the default blue accent color.
preview:
	swift build -c release --product Clip
	"$$(swift build -c release --show-bin-path)/Clip" --preview docs -AppleAccentColor 4
	sips -s format png -Z 256 Resources/AppIcon.svg --out docs/icon.png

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
	/usr/bin/log show --last 15m --info --style compact --predicate 'subsystem == "local.clip"'

clean:
	rm -rf build .build
