PROJECT := Osa.xcodeproj
SCHEME := Osa
FOCUS_SCHEME := OsaFocus

.PHONY: project build archive ipa focus-archive focus-ipa clean

project:
	xcodegen generate

build: project
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration Debug \
		-destination 'generic/platform=iOS Simulator' build CODE_SIGNING_ALLOWED=NO

archive: project
	xcodebuild -project $(PROJECT) -scheme $(SCHEME) -configuration Release \
		-destination 'generic/platform=iOS' -archivePath build/Osa.xcarchive archive \
		CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""

ipa: archive
	./scripts/build_ipa.sh build/Osa.xcarchive build/Osa-0.7.0.1.ipa

focus-archive: project
	xcodebuild -project $(PROJECT) -scheme $(FOCUS_SCHEME) -configuration Release \
		-destination 'generic/platform=iOS' -archivePath build/OsaFocus.xcarchive archive \
		CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY=""

focus-ipa: focus-archive
	./scripts/build_ipa.sh build/OsaFocus.xcarchive build/OsaFocus-0.7.0.1.ipa

clean:
	rm -rf build
