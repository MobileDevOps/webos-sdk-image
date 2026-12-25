IMAGE := mobiledevops/webos-sdk-image
CHROME ?= /Applications/Google Chrome.app/Contents/MacOS/Google Chrome
DIGESTS ?= digests

# Version of the webOS CLI, from the Dockerfile
WEBOS_CLI_VERSION := $(shell awk -F'"' '/WEBOS_CLI_VERSION=/ { print $$2; exit }' Dockerfile)

# The Git tag of a release has to be the webOS CLI version
release-check:
	@test "$(IMAGE_TAG)" = "$(WEBOS_CLI_VERSION)" || \
		{ echo "The Git tag $(IMAGE_TAG) has to be the webOS CLI version $(WEBOS_CLI_VERSION)"; exit 1; }

# The release workflow builds each architecture on its own runner, without emulation, and
# pushes it by digest. release-manifest tags the combined image.
release-digest: release-check
	docker buildx build --metadata-file metadata.json \
		--output type=image,name=$(IMAGE),push-by-digest=true,name-canonical=true,push=true .
	mkdir -p $(DIGESTS)
	jq -r '."containerimage.digest"' metadata.json > "$(DIGESTS)/$$(uname -m)"

release-manifest: release-check
	docker buildx imagetools create -t $(IMAGE):latest -t $(IMAGE):$(WEBOS_CLI_VERSION) \
		$$(sed 's|^|$(IMAGE)@|' $(DIGESTS)/*)

build:
	docker build --load -t $(IMAGE) .

lint:
	shellcheck bin/webos-build test/run.sh

test: build
	docker run --rm -v "$(CURDIR)/test:/src:ro" $(IMAGE) bash /src/run.sh

run:
	docker run -it --rm $(IMAGE) /bin/bash

social-preview:
	"$(CHROME)" --headless=new --hide-scrollbars --window-size=1280,640 --virtual-time-budget=5000 \
		--screenshot="$(CURDIR)/docs/images/social-preview.png" "file://$(CURDIR)/docs/images/social-preview.html"

.PHONY: release-check release-digest release-manifest build lint test run social-preview
