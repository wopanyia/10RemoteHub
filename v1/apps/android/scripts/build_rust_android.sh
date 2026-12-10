#!/usr/bin/env bash
# Cross-compile `remotehub-ffi` (JNI) and `remotehub-rootd` (optional Root evdev/uinput daemon)
# into Android jniLibs (.so) for arm64-v8a and armeabi-v7a (32-bit ARM v7a).

set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
V1_DIR="$(cd "${SCRIPT_DIR}/../../.." && pwd)"
JNI_ROOT="${V1_DIR}/apps/android/app/src/main/jniLibs"
mkdir -p "${JNI_ROOT}"

unset RUSTFLAGS
export CARGO_ENCODED_RUSTFLAGS="--remap-path-prefix=${HOME}=/home"$'\x1f'"--remap-path-prefix=${V1_DIR}=/src"

# abi:rust-triple pairs
ABIS=("arm64-v8a:aarch64-linux-android" "armeabi-v7a:armv7-linux-androideabi")

cc_for() {
  case "$1" in
    aarch64-linux-android) echo "aarch64-linux-android26" ;;
    armv7-linux-androideabi) echo "armv7a-linux-androideabi26" ;;
    *) echo "unknown-$1" ;;
  esac
}

cd "${V1_DIR}"

USE_CARGO_NDK=0
if command -v cargo-ndk >/dev/null 2>&1; then
  USE_CARGO_NDK=1
else
  : "${ANDROID_NDK_HOME:?Set ANDROID_NDK_HOME or install cargo-ndk}"
  HOST_TAG="$(uname -s | tr '[:upper:]' '[:lower:]')-$(uname -m)"
  NDK_BIN="${ANDROID_NDK_HOME}/toolchains/llvm/prebuilt/${HOST_TAG}/bin"
  [ -d "${NDK_BIN}" ] || NDK_BIN="$(find "${ANDROID_NDK_HOME}/toolchains/llvm/prebuilt" -maxdepth 2 -name bin -type d | head -n 1)"
fi

for pair in "${ABIS[@]}"; do
  abi="${pair%%:*}"
  triple="${pair##*:}"
  upper="$(echo "${triple}" | tr 'a-z-' 'A-Z_')"

  echo "==> remotehub-ffi ${abi} (${triple})"
  if [ "${USE_CARGO_NDK}" = "1" ]; then
    cargo ndk -t "${abi}" -o "${JNI_ROOT}" build --release -p remotehub-ffi --lib
  else
    env "CARGO_TARGET_${upper}_LINKER=${NDK_BIN}/$(cc_for "${triple}")-clang" \
        "CARGO_TARGET_${upper}_AR=${NDK_BIN}/llvm-ar" \
        cargo build --release --target "${triple}" -p remotehub-ffi --lib
    mkdir -p "${JNI_ROOT}/${abi}"
    cp "target/${triple}/release/libremotehub_ffi.so" "${JNI_ROOT}/${abi}/libremotehub_ffi.so"
  fi

  echo "==> remotehub-rootd ${abi} (${triple})"
  rootd_ok=0
  if [ "${USE_CARGO_NDK}" = "1" ]; then
    if cargo ndk -t "${abi}" build --release -p remotehub-hal-linux --bin remotehub-rootd; then
      rootd_ok=1
    fi
  else
    if env "CARGO_TARGET_${upper}_LINKER=${NDK_BIN}/$(cc_for "${triple}")-clang" \
           "CARGO_TARGET_${upper}_AR=${NDK_BIN}/llvm-ar" \
           cargo build --release --target "${triple}" -p remotehub-hal-linux --bin remotehub-rootd; then
      rootd_ok=1
    fi
  fi
  if [ "${rootd_ok}" = "1" ]; then
    mkdir -p "${JNI_ROOT}/${abi}"
    cp "target/${triple}/release/remotehub-rootd" "${JNI_ROOT}/${abi}/libremotehub_rootd.so"
  else
    echo "WARN: remotehub-rootd 未能在 ${abi} 上构建，跳过（不影响主功能，仅 Root 模式不可用）" >&2
  fi
done

if [ -x "${NDK_BIN:-}/llvm-strip" ]; then
  for pair in "${ABIS[@]}"; do
    abi="${pair%%:*}"
    for so in "${JNI_ROOT}/${abi}/libremotehub_ffi.so" "${JNI_ROOT}/${abi}/libremotehub_rootd.so"; do
      [ -f "${so}" ] && "${NDK_BIN}/llvm-strip" --strip-unneeded "${so}"
    done
  done
fi

for pair in "${ABIS[@]}"; do
  abi="${pair%%:*}"
  for so in "${JNI_ROOT}/${abi}/libremotehub_ffi.so" "${JNI_ROOT}/${abi}/libremotehub_rootd.so"; do
    [ -f "${so}" ] || continue
    if strings -a "${so}" | grep -qE "${HOME}|${V1_DIR}"; then
      echo "ERROR: ${so} still contains a local build-machine path" >&2
      exit 1
    fi
  done
done

ls -lh "${JNI_ROOT}"/*/ 2>/dev/null || true
