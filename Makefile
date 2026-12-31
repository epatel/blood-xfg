SHELL := bash
OUT ?= xfg
WEB ?= xfg-web

info: menu select

menu:
	echo "1 make check                - everything to run before a commit"
	echo "2 make test                 - only blood check and the unit tests"
	echo "3 make build                - build ./xfg (or OUT=path)"
	echo "4 make web                  - build ./xfg-web (or WEB=path), the editor"
	echo "5 make commands             - regenerate src/commands.blood and cards/xfg.md from self/model.xfg"
	echo "6 make tools                - agent tools: local changes and updates"
	echo "7 make tools_update         - update the agent tools, then show what changed"
	echo "8 make update_phony         - update .PHONY in Makefile"
	echo "9 make badges               - score the code with aihealth, and draw the badges of the README and the guide"
	echo "10 make mac                 - build wrappers/macos/build/xfg.app, the editor as a Mac app"
	echo "11 make mac_test            - build the Mac app, and test how it starts and stops the editor"
	echo "12 make mac_notarize        - sign the Mac app, let Apple check it, and make a zip for other people"

select:
	read -p ">>> " P ; "$(MAKE)" --no-print-directory menu | grep "^$$P " | cut -d ' ' -f2-3 | bash

.SILENT:

.PHONY: info menu select check test build web commands tools tools_update update_phony badges mac mac_test mac_notarize

# One build is shared by the scripts, which then run at the same time.
check: test
	set -e; blood lint; \
	work=$$(mktemp -d); trap 'rm -rf "$$work"' EXIT; \
	blood build xfg.main -o "$$work/xfg" > /dev/null; \
	blood build xfg.web.main -o "$$work/xfg-web" > /dev/null; \
	pids=; for t in self examples/codegen examples/depends examples/astros examples/recept examples/servers examples/complete_demo; do \
		XFG="$$work/xfg" sh $$t/test.sh > "$$work/$${t##*/}.txt" 2>&1 & pids="$$pids $$!"; \
	done; \
	XFG="$$work/xfg" python3 docs/check.py > "$$work/docs.txt" 2>&1 & pids="$$pids $$!"; \
	failed=0; for p in $$pids; do wait $$p || failed=1; done; \
	cat "$$work"/*.txt; \
	if [ $$failed = 0 ]; then echo "ok: all checks"; else echo "FAILED"; exit 1; fi

test:
	blood check
	blood test

build:
	blood build xfg.main -o "$(OUT)"

web:
	blood build xfg.web.main -o "$(WEB)"

commands:
	sh self/test.sh --write

tools:
	command -v ast >/dev/null || { echo "ast is not installed: see https://epatel.github.io/ai-setup-tool/"; exit 1; }
	ast status

tools_update:
	command -v ast >/dev/null || { echo "ast is not installed: see https://epatel.github.io/ai-setup-tool/"; exit 1; }
	ast update
	git diff --stat

update_phony:
	echo "##### Updating .PHONY targets #####"
	targets=$$(grep -E '^[a-zA-Z_][a-zA-Z0-9_-]*:' Makefile | grep -v '=' | cut -d: -f1 | tr '\n' ' '); \
	sed -i.bak "s/^\.PHONY:.*/.PHONY: $$targets/" Makefile && \
	echo "Updated .PHONY: $$targets" && \
	rm -f Makefile.bak

badges:
	python3 docs/badges.py

mac:
	sh wrappers/macos/build.sh

mac_test:
	sh wrappers/macos/test.sh

mac_notarize:
	sh wrappers/macos/notarize.sh
