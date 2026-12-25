#!/usr/bin/env bash
set -euo pipefail

BUILD_DIR="${1:-${BUILD_DIR:-}}"
if [[ -z "$BUILD_DIR" || ! -d "$BUILD_DIR" ]]; then
    echo "错误: BUILD_DIR 未指定或不存在: $BUILD_DIR" >&2
    exit 1
fi

# Older ONU feed packages hard-code the removed packages-feed Rust layout.
# The main-tree include supplies both build and runtime dependencies.
if [[ -f "$BUILD_DIR/include/rust-package.mk" ]]; then
    for pkg in airoha-ponctl airoha-pon-daemons; do
        makefile="$BUILD_DIR/feeds/pon_userspace/$pkg/Makefile"
        [[ -f "$makefile" ]] || continue
        sed -i \
            -e '/^PKG_BUILD_DEPENDS:=rust\/host$/d' \
            -e 's@^include $(TOPDIR)/feeds/packages/lang/rust/rust-package.mk$@include $(INCLUDE_DIR)/rust-package.mk@' \
            -e 's/$(RUST_ARCH_DEPENDS)/$(RUST_PKG_DEPENDS)/g' \
            -e '/^CARGO_PKG_ARGS[[:space:]]*[:?+]*=/d' \
            "$makefile"
        # This feed copies local Cargo sources without a vendor tarball.
        # Main-tree rust-package.mk forces --offline, and BuildPackage expands
        # Build/Compile during $(eval ...) parse time. The override must therefore
        # sit right after the include and BEFORE $(eval $(call BuildPackage,...)),
        # not appended at EOF. Apply to both packages (neither ships a vendor dir).
        sed -i \
            '/^include \$(INCLUDE_DIR)\/rust-package\.mk$/a CARGO_PKG_ARGS = --locked' \
            "$makefile"
        echo "pon_userspace_rust_compat: patched $pkg (main-tree rust-package.mk, online cargo --locked)"
    done
fi
