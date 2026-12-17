PROJECT := Osa.xcodeproj
SCHEME := Osa

.PHONY: project build archive ipa clean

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
	./scripts/build_ipa.sh

clean:
	rm -rf build
