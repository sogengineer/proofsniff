# Shared functions for tlc.sh, lean.sh, new-workdir.sh and run-examples.sh. Sourced, not executed.

proofsniff_die() { echo "$1" >&2; exit "${2:-1}"; }

# The work folder must not be inside any git repository, so nothing is ever written into the target.
# Walk the real path's ancestors for a .git entry ourselves, so git environment variables cannot bend the answer.
# Refuse when the folder cannot be resolved.
proofsniff_require_outside_git() {
  local dir="$1" cur
  cur="$(cd -P "$dir" 2>/dev/null && pwd -P)" || proofsniff_die "cannot resolve folder: $dir" 4
  while :; do
    if [ -e "$cur/.git" ]; then
      proofsniff_die "the work folder is inside a git repository: $dir ($cur)
Create it outside the target repository (for example under \$TMPDIR) with new-workdir.sh." 4
    fi
    [ "$cur" = "/" ] && break
    cur="$(dirname "$cur")"
  done
}

proofsniff_require_docker() {
  command -v docker >/dev/null 2>&1 || proofsniff_die "docker not found. Install and start Docker." 2
  docker info >/dev/null 2>&1 || proofsniff_die "Docker is not running. Start Docker." 2
}

# Run heavy checks one at a time: refuse if a TLC process is running, otherwise take an atomic
# lock directory that is removed on exit.
proofsniff_take_heavy_lock() {
  local lock="${TMPDIR:-/tmp}/proofsniff-heavy.lock"
  if pgrep -f tlc2 >/dev/null 2>&1; then
    proofsniff_die "a TLC run is already in progress. Run again when it finishes (one heavy check at a time)." 5
  fi
  mkdir "$lock" 2>/dev/null || proofsniff_die "another heavy check is running ($lock). Run again when it finishes; remove the folder if it is stale." 5
  PROOFSNIFF_HEAVY_LOCK="$lock"
  trap 'rmdir "$PROOFSNIFF_HEAVY_LOCK" 2>/dev/null' EXIT
}

# Build the image tagged with the fingerprint of the Dockerfile (plus an extra string) if it is missing.
# Prints the tag on stdout.
proofsniff_ensure_image() {
  local name="$1" dockerfile="$2" extra="$3"; shift 3
  local sum tag
  sum=$( { cat "$dockerfile"; printf '%s' "$extra"; } | shasum -a 256 | cut -c1-12)
  tag="$name:$sum"
  if ! docker image inspect "$tag" >/dev/null 2>&1; then
    echo "building image: $tag" >&2
    docker build -q -t "$tag" "$@" -f "$dockerfile" "$(dirname "$dockerfile")" >&2 \
      || proofsniff_die "cannot build image: $tag (on a checksum mismatch, check the pinned values in the Dockerfile)" 3
  fi
  printf '%s\n' "$tag"
}
