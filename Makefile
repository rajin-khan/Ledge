.PHONY: build test package verify screenshots icon format
build:
	./Scripts/build.sh
test:
	./Scripts/test.sh
package:
	./Scripts/package.sh
verify:
	./Scripts/verify.sh
screenshots:
	./Scripts/screenshots.sh
icon:
	./Scripts/icon.sh
format:
	xcrun swift-format format -i -r Sources Tests Tools
	xcrun clang-format -i Sources/Platform/*.h Sources/Platform/*.c Tests/*.c
