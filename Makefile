.DEFAULT_GOAL := help
PYTHON ?= python3
export LUA ?= lua
export LUAC ?= luac
export ADDON
RUN = $(PYTHON) packages/addon-tools/addons.py $@ $(if $(ADDON),"$$ADDON")

.PHONY: help setup new check syntax lint format format-check test test-tools build package ci clean unit functional functional-setup functional-check
help:
	@echo "make guard-main              Install the local direct-push guard"
	@echo 'make setup                   Install the locked mise toolchain'
	@echo 'make new ADDON=bagnotes      Scaffold an independent add-on'
	@echo 'make check                   Validate manifests and runtime files'
	@echo 'make syntax | lint           Parse Lua or check WoW APIs'
	@echo 'make format | format-check   Apply formatting or check without writing'
	@echo 'make test | test-tools       Run Lua unit tests or repository tooling tests'
	@echo "make unit                    Run Lua and tooling unit tests"
	@echo 'make functional-check        Type-check and lint browser tests'
	@echo "make functional              Run Playwright against hosted UIForever"
	@echo 'make build                   Check, test and package (alias: package)'
	@echo 'make ci                      Run Lua, tooling and package checks'
	@echo 'make clean                   Remove generated add-on ZIPs'
	@echo 'Use ADDON=goldmaker to scope builds or individual checks.'

setup:
	@mise install --locked make node pnpm python conda:lua stylua gh github:TradeSkillMaster/wowlua-ls

new:
	@$(RUN)
	pnpm install --lockfile-only --ignore-scripts

check clean:
	@$(RUN)

syntax lint test format format-check:
	@$(RUN)

test-tools:
	@$(LUA) packages/test-kit/src/spec.test.lua
	@$(PYTHON) packages/addon-tools/test_addons.py
	@$(PYTHON) .github/scripts/test_merge.py
	@$(PYTHON) packages/addon-tools/test_toolchain.py

build: check syntax lint format-check test
	@$(PYTHON) packages/addon-tools/addons.py package $(if $(ADDON),"$$ADDON")

package: build

ci: override export SUITE :=
ci: unit build

unit: test test-tools

functional-check:
	pnpm install --ignore-scripts --frozen-lockfile
	pnpm run check

functional-setup: functional-check
	pnpm exec playwright install chromium --only-shell

functional: functional-setup
	$(MAKE) build SUITE=
	pnpm --filter "./src/$(if $(ADDON),$(ADDON),*)" run functional

.PHONY: guard-main
guard-main:
	@! git config --get core.hooksPath || { echo 'Existing hooks path. Integrate .githooks/pre-push manually.'; exit 1; }
	@hook=$$(git rev-parse --git-path hooks/pre-push); \
	if test -e "$$hook"; then cmp .githooks/pre-push "$$hook" && test -x "$$hook"; \
	else install -m 755 .githooks/pre-push "$$hook"; fi
