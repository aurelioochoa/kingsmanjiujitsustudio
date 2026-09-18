PROJECT       := kingsmanjiujitsustudio.com
TAGLINE       := static one-page site for the studio, no build step
HELP_VARS      = PORT=$(PORT)  BASE=$(BASE)  PY=$(PY)
HELP_EXAMPLE   = make run PORT=9000

# ─── Preamble ────────────────────────────────────────────────────────────────
# -e stops a recipe at the first failing command; -o pipefail stops a gate that
# pipes through a filter from reporting the filter's exit code instead of the
# command's — without it, a suite that fails into `tail` "passes".
SHELL         := /usr/bin/env bash
.SHELLFLAGS   := -eo pipefail -c
.DEFAULT_GOAL := help
MAKEFLAGS     += --no-print-directory

# ─── Colour ──────────────────────────────────────────────────────────────────
# MAKE_TERMOUT (GNU Make >= 4.1) is set only when stdout is a terminal, and is
# the only reliable test available here: `test -t 1` inside $(shell ...) always
# reports false, because make captures that command's stdout through a pipe.
# So `make help | less` and CI logs stay clean. NO_COLOR disables, FORCE_COLOR
# overrides both.
COLOR ?= $(if $(MAKE_TERMOUT),1,0)
ifdef NO_COLOR
  COLOR := 0
endif
ifdef FORCE_COLOR
  COLOR := 1
endif
ifeq ($(COLOR),1)
  # Real ESC bytes, so a plain `echo` renders them without needing -e.
  C_HEAD := $(shell printf '\033[1m')
  C_CMD  := $(shell printf '\033[36m')
  C_OK   := $(shell printf '\033[32m')
  C_WARN := $(shell printf '\033[33m')
  C_ERR  := $(shell printf '\033[31m')
  C_DIM  := $(shell printf '\033[2m')
  C_OFF  := $(shell printf '\033[0m')
endif

# Explains why a core verb does not apply here, then fails.
NA = @printf '  $(C_ERR)make $@$(C_OFF) does not apply to $(PROJECT).\n  $(C_DIM)%s$(C_OFF)\n\n' $(1) >&2; exit 2

# Width of the target-name column in help; widen it where names are long.
HELP_PAD ?= 18

# PROJECT, TAGLINE, HELP_VARS and HELP_EXAMPLE are interpolated into a
# single-quoted shell string below, so none of them may contain an apostrophe.
##@ General
.PHONY: help
help: ## List the available targets
	@printf '\n  $(C_HEAD)$(PROJECT)$(C_OFF) — $(TAGLINE)\n'
	@printf '  $(C_DIM)usage: make <target>$(C_OFF)\n'
	@awk 'BEGIN { FS = ":.*?## " } \
	  /^##@ / { printf "\n  $(C_HEAD)%s$(C_OFF)\n", substr($$0, 5); next } \
	  /^[a-zA-Z0-9_.-]+:.*?## / { printf "    $(C_CMD)%-$(HELP_PAD)s$(C_OFF) %s\n", $$1, $$2 }' \
	  $(MAKEFILE_LIST)
	@printf '\n  $(C_DIM)Variables:$(C_OFF) $(HELP_VARS)\n'
	@printf '  $(C_DIM)Example:$(C_OFF)   $(HELP_EXAMPLE)\n\n'

# ─── End of the shared block ─────────────────────────────────────────────────

HELP_PAD := 14

##@ Setup
.PHONY: setup
setup: doctor ## First run on a fresh clone: check the prerequisite tools

# Kingsman Jiu Jitsu Studio — static one-page site (no build).
# Makefile is a thin dispatcher over plain shell commands (this repo has
# no package.json). Serve, refresh photos from the scraped IG JSON, verify.

PORT  ?= 8091
BASE  ?= http://127.0.0.1:$(PORT)
PY    ?= python3

##@ Running
.PHONY: dev
dev: serve ## Same as run: the site is served as-is, with no build step

.PHONY: run
run: serve ## Serve the site locally (PORT=8091)

.PHONY: build
build: ## Not applicable here
	$(call NA,'There is no build step: this is plain HTML served as-is. Use make run.')

serve: ## Serve the site locally (default http://127.0.0.1:8091; Ctrl-C to stop)
	bunx http-server . -p $(PORT) -c-1

##@ Content
photos: ## (Re)download Instagram photos from the scraped profile JSON into assets/
	$(PY) scripts/download_instagram_photos.py $$(ls dataset_instagram-profile-scraper_*.json 2>/dev/null | head -1)

pages: ## Regenerate the individual class pages (pages/clases/*.html)
	$(PY) scripts/build_pages.py

##@ Gates
.PHONY: test
test: ## Not applicable here
	$(call NA,'There is no unit-test suite. `make check` verifies the served site.')

check: assets ## Verify the served site: assets 200, internal links, JSON-LD validity
	$(PY) scripts/check.py $(BASE)

assets: ## Verify asset provenance: nada de Chile puede ser material de Guayaquil
	$(PY) scripts/check_assets.py

verify: check ## Run `make serve` first, then verify the live site

##@ Diagnostics
doctor: ## Check prerequisite tools (python3 + bun, or python3 + node/npx)
	@command -v $(PY) >/dev/null 2>&1 || { echo "error: python3 not found"; exit 1; }
	@echo "python3: OK"
	@if command -v bun >/dev/null 2>&1; then echo "bun: OK"; \
	elif command -v npx >/dev/null 2>&1; then echo "npx: OK"; \
	else echo "error: need 'bun' or 'node/npx' to serve via http-server"; exit 1; fi

.PHONY: fmt
fmt: ## Not applicable here
	$(call NA,'No formatter is configured for this repo.')

##@ Cleaning
.PHONY: clean
clean: ## Not applicable here
	$(call NA,'Nothing here is generated into an ignored directory; pages/ is tracked.')

.PHONY: distclean
distclean: clean ## Not applicable here, same as clean
