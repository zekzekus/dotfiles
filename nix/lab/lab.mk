# Disposable QEMU/KVM recovery lab; see nix/docs/recovery-lab.md. Included by
# the root Makefile. LAB names a VM, never a host, path or device.
# SOFTWARE=1 disables VirGL; INSTALLER=1 and MEDIA=1 attach the installer ISO
# and the prepared read-only media; SSH=1 forwards 127.0.0.1:2222 to the guest;
# UBUNTU=1 creates a running Ubuntu server to convert; REPLACES=old creates
# different hardware that takes over the identity of lab `old`; ADDS=old creates
# a second host, nixos2, authorized by it; REV picks the commit `lab-prepare` exports.
.PHONY: lab-check lab-new lab-prepare lab-online lab-desktop lab-boot lab-destroy lab-removal-check

LAB_RUN = nix run --impure $(FLAKE)\#lab --

lab-check:
	@$(LAB_RUN) check

lab-new:
	@$(LAB_RUN) new "$(LAB)" $(if $(filter 1,$(SOFTWARE)),--software) $(if $(filter 1,$(UBUNTU)),--ubuntu) $(if $(REPLACES),--replaces "$(REPLACES)") $(if $(ADDS),--adds "$(ADDS)")

lab-prepare:
	@$(LAB_RUN) prepare "$(LAB)" $(if $(REV),"$(REV)")

lab-desktop:
	@$(LAB_RUN) desktop "$(LAB)"

lab-online:
	@$(LAB_RUN) online "$(LAB)" "$(LOGIN)"

lab-boot:
	@$(LAB_RUN) boot "$(LAB)" $(if $(filter 1,$(INSTALLER)),--installer) $(if $(filter 1,$(MEDIA)),--media) $(if $(filter 1,$(SOFTWARE)),--software) $(if $(filter 1,$(DESKTOP)),--desktop) $(if $(filter 1,$(KEY)),--key) $(if $(filter 1,$(SSH)),--ssh)

lab-destroy:
	@$(LAB_RUN) destroy "$(LAB)"

lab-removal-check:
	@$(LAB_RUN) removal-check $(if $(REV),"$(REV)")
