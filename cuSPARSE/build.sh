#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cuda_bin="$(command -v nvcc || true)"

failures=()
skipped=()
built_count=0

prepend_path() {
  local dir="$1"
  local var_name="$2"
  local current_value="${!var_name:-}"

  [[ -d "${dir}" ]] || return 0

  if [[ -n "${current_value}" ]]; then
    printf -v "${var_name}" '%s:%s' "${dir}" "${current_value}"
  else
    printf -v "${var_name}" '%s' "${dir}"
  fi
  export "${var_name}"
}

if [[ -z "${cuda_bin}" ]]; then
  echo "nvcc not found in PATH" >&2
  exit 1
fi

cuda_toolkit="$(cd "$(dirname "${cuda_bin}")/.." && pwd)"
cuda_target_dir="${cuda_toolkit}/targets/x86_64-linux"

prepend_path "${cuda_target_dir}/lib" LIBRARY_PATH
prepend_path "${cuda_target_dir}/lib" LD_LIBRARY_PATH
prepend_path "${cuda_toolkit}/lib64" LIBRARY_PATH
prepend_path "${cuda_toolkit}/lib64" LD_LIBRARY_PATH

for dir in "${script_dir}"/*/; do
  [[ -d "${dir}" ]] || continue

  sample_dir="${dir%/}"
  sample_name="$(basename "${sample_dir}")"

  if [[ ! -f "${sample_dir}/Makefile" ]]; then
    echo "Skipping ${sample_name}: no Makefile"
    skipped+=("${sample_name}")
    continue
  fi

  echo "==> Building ${sample_name}"
  if make -C "${sample_dir}"; then
    built_count=$((built_count + 1))
  else
    failures+=("${sample_name}")
  fi
done

if (( ${#skipped[@]} > 0 )); then
  printf 'Skipped directories: %s\n' "${skipped[*]}"
fi

if (( ${#failures[@]} > 0 )); then
  printf 'Failed builds: %s\n' "${failures[*]}" >&2
  exit 1
fi

echo "Built ${built_count} sample(s)."
