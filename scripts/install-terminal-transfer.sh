#!/usr/bin/env bash
# Install the VPS half of ttyd's built-in trzsz transfers.
set -euo pipefail

version=v1.2.1
local_bin="${HOME}/.local/bin"
mkdir -p "$local_bin"

if [[ -x "$HOME/bin/mise" ]]; then
  go_command=("$HOME/bin/mise" exec -- go)
elif command -v go >/dev/null 2>&1; then
  go_command=(go)
else
  printf 'Go is required. Run ./manage.sh install-deps first.\n' >&2
  exit 1
fi

# The Go module checksum database verifies downloaded sources.
GOBIN="$local_bin" "${go_command[@]}" install \
  "github.com/trzsz/trzsz-go/cmd/trz@${version}" \
  "github.com/trzsz/trzsz-go/cmd/tsz@${version}"
"$local_bin/trz" --version
"$local_bin/tsz" --version
printf 'Ready: reload ttyd, then use upload or download FILE.\n'
