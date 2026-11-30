#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

if [[ ! -f "release/win-unpacked/SSH Nexus.exe" ]]; then
  echo "release/win-unpacked is missing; building the Windows directory first..." >&2
  rm -rf node_modules/cpu-features release/win-unpacked
  npx electron-builder --win dir
fi

# Keep Chromium language packs needed by SSH Nexus' eight UI locales. Electron
# ships dozens of unrelated packs; pruning them keeps the downloadable
# installer below workspace/browser file-size limits without affecting the app.
if [[ -d "release/win-unpacked/locales" ]]; then
  find "release/win-unpacked/locales" -maxdepth 1 -type f -name '*.pak' \
    ! -name 'en-US.pak' ! -name 'en-GB.pak' ! -name 'ja.pak' \
    ! -name 'zh-CN.pak' ! -name 'ko.pak' ! -name 'es.pak' \
    ! -name 'es-419.pak' ! -name 'fr.pak' ! -name 'de.pak' \
    ! -name 'pt-BR.pak' -delete
fi
# Electron's optional SwiftShader/Vulkan fallback is not used by this
# Windows 11 terminal client (Chromium uses ANGLE/D3D11). Omitting it saves
# enough space for reliable browser/workspace delivery while retaining the
# D3D compiler and normal hardware/software rendering paths.
rm -f release/win-unpacked/vk_swiftshader.dll \
      release/win-unpacked/vk_swiftshader_icd.json \
      release/win-unpacked/vulkan-1.dll \
      release/win-unpacked/dxcompiler.dll \
      release/win-unpacked/dxil.dll

VERSION="$(node -p "require('./package.json').version")"
FILE_VERSION="${VERSION}.0"
MAKENSIS="${MAKENSIS:-}"
if [[ -z "$MAKENSIS" ]]; then
  MAKENSIS="$(find "$HOME/.cache/electron-builder" -type f -path '*/linux/makensis' -perm -u+x 2>/dev/null | head -n 1 || true)"
fi
if [[ -z "$MAKENSIS" || ! -x "$MAKENSIS" ]]; then
  echo "Linux makensis was not found. Run electron-builder once so its NSIS toolchain is downloaded." >&2
  exit 1
fi

rm -f "release/SSH-Nexus-Setup-${VERSION}.exe"
"$MAKENSIS" \
  -DAPP_VERSION="$VERSION" \
  -DAPP_FILE_VERSION="$FILE_VERSION" \
  -DPROJECT_DIR="$ROOT" \
  installer/ssh-nexus.nsi

echo "Created: $ROOT/release/SSH-Nexus-Setup-${VERSION}.exe"
