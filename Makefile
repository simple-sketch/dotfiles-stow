SHELL := /bin/sh
SHFMT_FILES := check-setup.sh bash/.bashrc bash/.bash_profile bash/.local/bin/manpager bash/.local/bin/vsva bash/.local/bin/sysupdate

.PHONY: check check-shell check-sway check-noctalia check-monitor-profiles check-links format-shell

# .githooks/pre-commit runs this; enable it with: git config core.hooksPath .githooks
check: check-shell check-sway check-noctalia check-monitor-profiles

check-shell:
	shellcheck --shell=bash --external-sources --source-path=SCRIPTDIR bash/.bashrc bash/.bash_profile
	shellcheck --shell=sh check-setup.sh bash/.local/bin/manpager bash/.local/bin/vsva bash/.local/bin/sysupdate newsboat/.local/bin/newsboat-open buku/.local/bin/fzbuku swayimg/.local/bin/swayimg-launch sway/.config/sway/scripts/*/*.sh sway/.config/sway/audio-services/*/run sway/.config/sway/audio-services/*/finish
	shfmt --diff --indent 4 --case-indent $(SHFMT_FILES)

check-sway:
	sway --validate --config sway/.config/sway/config

check-noctalia:
	noctalia config validate noctalia/.config/noctalia

check-monitor-profiles:
	python3 -B sway/.config/sway/scripts/monitor-profiles/tests/test_profiles.py

# Needs every package linked, so `check` leaves it out.
# Fail on conflicts, and on files that are not linked into the home directory yet.
check-links:
	@plan=$$(stow --simulate --verbose --target="$$HOME" */ 2>&1) || { printf '%s\n' "$$plan"; exit 1; }; \
	if printf '%s\n' "$$plan" | grep -E '^(LINK|UNLINK|MKDIR|MV):'; then \
		echo 'not linked yet; run: stow PACKAGE'; exit 1; \
	fi

format-shell:
	shfmt --write --indent 4 --case-indent $(SHFMT_FILES)
