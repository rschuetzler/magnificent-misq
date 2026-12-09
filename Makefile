# Typst IS journal templates. See README.md ("Maintaining") for the workflow.
# Most targets take PKG=<package directory name>, e.g. PKG=jovial-jmis.
SHELL := /bin/bash
PKGS  := $(notdir $(patsubst %/typst.toml,%,$(wildcard packages/*/typst.toml)))

.PHONY: help list fonts check check-all stage thumbnail bump release publish publish-dry clean

help: ## Show available targets
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'
	@echo "  packages:    $(PKGS)"

list: ## List packages and their versions
	@for p in $(PKGS); do printf "%-20s %s\n" $$p "$$(grep -m1 '^version' packages/$$p/typst.toml | cut -d'"' -f2)"; done

fonts: ## Download Times New Roman into fonts/ (for Linux machines without it)
	@scripts/fonts.sh

check: ## Lint, compile, init-test and package-check one package (PKG=...)
	@scripts/check.sh $(PKG)

check-all: ## Run check on every package
	@set -e; for p in $(PKGS); do scripts/check.sh $$p; done

stage: ## Copy a package into build/packages for local compiles (PKG=...)
	@scripts/stage.sh $(PKG)

thumbnail: ## Regenerate a package's thumbnail.png (PKG=...)
	@scripts/thumbnail.sh $(PKG)

bump: ## Set a new version everywhere (PKG=... V=x.y.z)
	@scripts/bump.sh $(PKG) $(V)

release: ## Tag and push <pkg>-v<version> from main; CI opens the Universe PR (PKG=... [NOTES="..."])
	@NOTES="$(NOTES)" scripts/release.sh $(PKG)

publish: ## Open the Universe PR from this machine instead of CI (PKG=... [NOTES="..."])
	@scripts/check.sh $(PKG) && NOTES="$(NOTES)" scripts/publish.sh $(PKG)

publish-dry: ## Show what publish would push and the PR body, without pushing (PKG=...)
	@scripts/stage.sh $(PKG) >/dev/null && DRY_RUN=1 NOTES="$(NOTES)" scripts/publish.sh $(PKG)

clean: ## Remove build outputs
	rm -rf build/
