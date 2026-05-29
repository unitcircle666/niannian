.PHONY: generate
generate:
	xcodegen generate
	./scripts/postgenerate.sh

.PHONY: build
build: generate
	xcodebuild -project Niannian.xcodeproj -scheme Niannian -sdk iphonesimulator -configuration Debug -destination 'generic/platform=iOS Simulator' build CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO

.PHONY: test-build
test-build: generate
	xcodebuild -project Niannian.xcodeproj -scheme Niannian -sdk iphonesimulator -configuration Debug -destination 'generic/platform=iOS Simulator' build-for-testing CODE_SIGN_IDENTITY="" CODE_SIGNING_REQUIRED=NO CODE_SIGNING_ALLOWED=NO

.PHONY: clean
clean:
	rm -rf build/ Niannian.xcodeproj/
