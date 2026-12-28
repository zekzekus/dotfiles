.PHONY: help doctor keys home home-build darwin darwin-build brew-upgrade nixos nixos-build update update-amp update-amp-acp update-grokbot update-helium update-neomacs update-emacs update-pinned install-plan check fmt clean

USER := $(shell whoami)
HOST := $(shell hostname -s)
FLAKE := .
UNAME := $(shell uname)

help:
	@echo "Dotfiles Management"
	@echo "==================="
	@echo ""
	@echo "Detected: $(USER)@$(HOST)"
	@echo ""
	@echo "Available commands:"
	@echo "  make doctor        - Read-only preflight (RUNTIME=1 adds post-login readiness checks)"
	@echo "  make keys          - Restore SSH (incl. GitLab) + GPG signing keys from 1Password (once per machine)"
	@echo "  make home          - Switch standalone home-manager (Linux; not used on Darwin)"
	@echo "  make home-build    - Plan standalone home-manager (dry-run, does not build)"
	@echo "  make darwin        - Rebuild nix-darwin system (macOS; includes Home Manager)"
	@echo "  make darwin-build  - Build nix-darwin system without switching"
	@echo "  make brew-upgrade  - Upgrade outdated Homebrew casks and App Store apps (macOS)"
	@echo "  make nixos         - Rebuild NixOS system (includes integrated Home Manager)"
	@echo "  make nixos-build   - Plan NixOS system (dry-run, does not build)"
	@echo "  make update        - Update flake inputs + pinned versions"
	@echo "  make update-amp    - Pin amp.nix to latest published amp version"
	@echo "  make update-amp-acp - Pin amp-acp.nix to latest amp-acp release"
	@echo "  make update-grokbot - Pin grokbot.nix to latest stable Grok Bot release"
	@echo "  make update-helium - Pin helium.nix to latest helium-linux release"
	@echo "  make update-neomacs - Pin Neomacs to the latest stable release"
	@echo "  make update-pinned - Update pinned applications only"
	@echo "  make update-emacs  - Refresh Ghostel and Parinfer modules for the current lock"
	@echo "  make install-plan HOST=nixos - Read-only install preview: disks to erase and keep"
	@echo "  make install HOST=nixos - Live installer only: confirm a blank disk and install recovery (ERASE=1 allows a used disk)"
	@echo "      DISK=/dev/disk/by-id/... - Target disk of a new machine; ADMIN_KEY=file.pub - Key-only SSH into recovery"
	@echo "  make install-finish HOST=nixos - Resume checkout and password setup on mounted recovery"
	@echo "  make enroll-age HOST=nixos2 RECIPIENT=path - Grant a new NixOS host access from an authorized machine before install (public recipient file)"
	@echo "  make bootstrap HOST=nixos [AGE_KEY=path|1password] - Verify recovery identity and switch to the desktop"
	@echo "  make lab-check     - Disposable VM recovery lab (see nix/docs/recovery-lab.md)"
	@echo "  make check         - Run all checks (format, deadnix, statix)"
	@echo "  make fmt           - Format all Nix files with alejandra"
	@echo "  make clean         - Clean build artifacts"
	@echo ""

doctor:
	@bash scripts/doctor --host "$(HOST)" --user "$(USER)" --flake "$(FLAKE)" $(if $(TARGET),--target "$(TARGET)") $(if $(filter 1,$(RUNTIME)),--runtime)

keys:
	@bash scripts/restore-keys $(if $(SSH_ITEM),--ssh-item "$(SSH_ITEM)")

home:
	@if [ "$(UNAME)" = "Darwin" ]; then \
		echo "Error: home-manager is integrated into the darwin system here (no standalone homeConfigurations for this host)."; \
		echo "Use 'make darwin' instead — it applies your home config too."; \
		exit 1; \
	fi
	@echo "Switching home-manager for $(USER)@$(HOST)..."
	home-manager switch -b hm-backup --impure --flake $(FLAKE)#$(USER)@$(HOST)

home-build:
	@if [ "$(UNAME)" = "Darwin" ]; then \
		echo "Error: home-manager is integrated into the darwin system here (no standalone homeConfigurations for this host)."; \
		echo "Use 'make darwin-build' instead."; \
		exit 1; \
	fi
	@echo "Building home-manager for $(USER)@$(HOST)..."
	nix build --impure --dry-run $(FLAKE)#homeConfigurations.\"$(USER)@$(HOST)\".activationPackage

darwin:
	@if [ "$(UNAME)" = "Darwin" ]; then \
		echo "Rebuilding nix-darwin for $(HOST)..."; \
		sudo darwin-rebuild switch --impure --flake $(FLAKE)#$(HOST); \
	else \
		echo "Error: Not a macOS system"; \
		exit 1; \
	fi

darwin-build:
	@if [ "$(UNAME)" = "Darwin" ]; then \
		echo "Building nix-darwin for $(HOST)..."; \
		nix build --impure $(FLAKE)#darwinConfigurations.$(HOST).system; \
	else \
		echo "Error: Not a macOS system"; \
		exit 1; \
	fi

brew-upgrade:
	@if [ "$(UNAME)" = "Darwin" ]; then \
		brew update && brew upgrade && mas upgrade; \
	else \
		echo "Error: Not a macOS system"; \
		exit 1; \
	fi

nixos:
	@if [ -f /etc/NIXOS ]; then \
		echo "Rebuilding NixOS system $(HOST)..."; \
		sudo nixos-rebuild switch --impure --flake $(FLAKE)#$(HOST); \
	else \
		echo "Error: Not a NixOS system"; \
		exit 1; \
	fi

nixos-build:
	@if [ -f /etc/NIXOS ]; then \
		echo "Building NixOS system $(HOST)..."; \
		nix build --impure --dry-run $(FLAKE)#nixosConfigurations.$(HOST).config.system.build.toplevel; \
	else \
		echo "Error: Not a NixOS system"; \
		exit 1; \
	fi

update: update-pinned
	@echo "Updating flake inputs..."
	nix flake update
	@./scripts/update-emacs

update-emacs:
	@./scripts/update-emacs

update-amp:
	@./scripts/update-amp

update-amp-acp:
	@./scripts/update-amp-acp

update-grokbot:
	@./scripts/update-grokbot

update-helium:
	@./scripts/update-helium

update-neomacs:
	@./scripts/update-neomacs

# Keep the documented order even when invoked with make -j.
.NOTPARALLEL: update-pinned
update-pinned: update-amp update-amp-acp update-grokbot update-helium update-neomacs

# A live installer's own hostname is `nixos` too. Only accept an explicit HOST.
.PHONY: install install-finish bootstrap enroll-age
install-plan install install-finish bootstrap enroll-age: export INSTALL_HOST := $(if $(filter command line,$(origin HOST)),$(HOST))
# Never reinterpret an old remote command as a local disk operation.
ifneq ($(filter install-plan install install-finish bootstrap,$(MAKECMDGOALS)),)
ifneq ($(strip $(REMOTE)$(HOST_KEY)),)
$(error Select a local HOST explicitly. For SSH, log in first and run make on the target)
endif
endif
install-plan install install-finish: export INSTALL_ERASE := $(if $(filter command line,$(origin ERASE)),$(ERASE))
install-plan install install-finish: export INSTALL_DISK := $(if $(filter command line,$(origin DISK)),$(DISK))
install-plan install install-finish: export INSTALL_ADMIN_KEY := $(if $(filter command line,$(origin ADMIN_KEY)),$(ADMIN_KEY))
install-plan:
	@bash scripts/install-plan --host "$$INSTALL_HOST"

install install-finish:
	@bash scripts/install "$@" "$$INSTALL_HOST"

enroll-age:
	@python3 scripts/enroll-age "$$INSTALL_HOST" "$$RECIPIENT"

bootstrap:
	@bash scripts/bootstrap "$$INSTALL_HOST" "$$AGE_KEY"

check:
	@echo "Checking flake..."
	nix flake check --impure

fmt:
	@echo "Formatting Nix files..."
	nix fmt

clean:
	@echo "Cleaning build artifacts..."
	rm -rf result

-include nix/lab/lab.mk
