APP := dist/Americano.app
PRODUCT := $(APP)/Contents/MacOS/Americano
ICON := $(APP)/Contents/Resources/Americano.icns
SOURCES := $(wildcard Sources/Americano/*.swift)
TEST_FRAMEWORKS := $(shell xcode-select --print-path)/Library/Developer/Frameworks
ifneq ($(wildcard $(TEST_FRAMEWORKS)/Testing.framework),)
TEST_FLAGS := --build-system native -Xswiftc -F"$(TEST_FRAMEWORKS)" -Xlinker -rpath -Xlinker "$(TEST_FRAMEWORKS)"
endif

.PHONY: app run test
app: $(PRODUCT) $(ICON) $(APP)/Contents/Info.plist
	codesign --force --sign - --identifier local.americano.Americano "$(APP)"
	codesign --verify --strict "$(APP)"

$(PRODUCT): $(SOURCES) Makefile
	mkdir -p "$(@D)"
	swiftc -O -whole-module-optimization -target $$(uname -m)-apple-macosx13.0 $(SOURCES) -o "$@"

$(ICON): Support/DrawIcon.swift
	mkdir -p "$(@D)" .build/Americano.iconset
	swift Support/DrawIcon.swift .build/Americano.iconset
	iconutil -c icns .build/Americano.iconset -o "$@"

$(APP)/Contents/Info.plist: Support/Info.plist
	plutil -lint "$<"
	mkdir -p "$(@D)"
	cp "$<" "$@"

run: app
	open "$(APP)"

test:
	swift test $(TEST_FLAGS) --disable-xctest
