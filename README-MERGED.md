# MateBook E 2022 (DRC-WXX) CachyOS kernel — three-way merged patch set

Base: v8wzge/cachyos-kernel-for-matebooke build pipeline (GitHub Actions + Docker makepkg).
Target: CachyOS `linux-cachyos` 7.3.9, package renamed to `linux-cachyos-matebooke`
so `pacman -Syu` never overwrites it with the official kernel.

## Patch set (apply order matters)

1. `0001-cuxc-drc-wxx-quirk-hsync-te-initial-commit.patch`
   From cuxc/Huawei-DRC-WXX, rebased to the CachyOS 7.3.9-1 source tree.
   DMI quirk (exact HUAWEI/DRC-WXX) that disables DSB, skips the initial
   display commit, allows initial fastset; TRANS_HSYNC write+readout for
   dual-link command mode; TE pin fix; stop periodic frame update before
   disabling the transcoder.
   The original cuxc VBT-GPIO-skip section was dropped: it is unconditional
   and would block the resume GPIO replay from patch 0004.
2. `0002-macrwfuse-0040-gpio-bypass.patch`
   Skip native MIPI GPIO sequences, keep firmware panel state.
   `i915.dsi_native_gpio_bypass=-1/0/1`.
3. `0003-macrwfuse-0042-cursor-frame-update.patch`
   Frame update after legacy cursor update (command-mode panel).
4. `0004-macrwfuse-0043-resume-gpio-replay.patch`
   Replay native GPIOs on resume. `i915.dsi_native_gpio_resume=-1/0/1/2`.

Not included: macrwfuse 0041 (DSB block for DSI) — DSB is already disabled
by the cuxc DMI quirk via `enable_dsb=false`.

## Verification done (2026-12-18)

All four patches apply with `patch -p1 --fuzz=0`, zero rejects, against the
actual CachyOS `cachyos-7.3.9-1.tar.gz` source (i915 display directory),
in the order above. Not yet compile-tested; first Actions build is the
compile test. Check the build log for four `Applying patch 000x...` lines.

## Workflow changes vs upstream v8wzge

- Default kernel `linux-cachyos` (EEVDF), not bore.
- Performance governor NOT forced (9-15W tablet).
- `processor_opt` input: GENERIC_V4 default (AVX-512 confirmed on the target machine 2026-12-18), GENERIC_V3 if
  needed.
- `makepkg` failure is no longer swallowed by `|| true`.
- Patch insertion and pkgbase rename are verified with grep, build aborts
  if either sed silently stops matching.
