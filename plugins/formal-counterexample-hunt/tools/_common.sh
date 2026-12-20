# tlc.sh・lean.sh・new-workdir.sh・run-examples.sh が読む共通の関数。直接は実行しない。

fch_die() { echo "$1" >&2; exit "${2:-1}"; }

# 作業フォルダは、どの git のリポジトリの中にも置かない（対象のリポジトリに書かないため）。
# git の探しを曲げる環境変数に左右されないよう、実のパスの祖先に .git（フォルダかファイル）が無いかを自分で辿る。
# 判じられないとき（フォルダが無い）は断る。
fch_require_outside_git() {
  local dir="$1" cur
  cur="$(cd -P "$dir" 2>/dev/null && pwd -P)" || fch_die "フォルダを判じられない: $dir" 4
  while :; do
    if [ -e "$cur/.git" ]; then
      fch_die "作業フォルダが git のリポジトリの中にある: $dir（$cur）
対象のリポジトリの外（例: \$TMPDIR の下）に作る。new-workdir.sh を使う。" 4
    fi
    [ "$cur" = "/" ] && break
    cur="$(dirname "$cur")"
  done
}

fch_require_docker() {
  command -v docker >/dev/null 2>&1 || fch_die "docker が無い。Docker を入れて起動する" 2
  docker info >/dev/null 2>&1 || fch_die "Docker が動いていない。Docker を起動する" 2
}

# 重い検査を1本ずつにする。動いている TLC があれば断り、無ければ印のフォルダを原子的に作って持つ（終わると消す）
fch_take_heavy_lock() {
  local lock="${TMPDIR:-/tmp}/fch-heavy.lock"
  if pgrep -f tlc2 >/dev/null 2>&1; then
    fch_die "動いている TLC がある。終わってから流す（重い検査は1本ずつ）" 5
  fi
  mkdir "$lock" 2>/dev/null || fch_die "ほかの重い検査が動いている（$lock）。終わってから流す。残骸なら消す" 5
  FCH_HEAVY_LOCK="$lock"
  trap 'rmdir "$FCH_HEAVY_LOCK" 2>/dev/null' EXIT
}

# Dockerfile の指紋（と追加の文字列）を札にしたイメージが無ければ組む。札を標準出力に出す
fch_ensure_image() {
  local name="$1" dockerfile="$2" extra="$3"; shift 3
  local sum tag
  sum=$( { cat "$dockerfile"; printf '%s' "$extra"; } | shasum -a 256 | cut -c1-12)
  tag="$name:$sum"
  if ! docker image inspect "$tag" >/dev/null 2>&1; then
    echo "イメージを組む: $tag" >&2
    docker build -q -t "$tag" "$@" -f "$dockerfile" "$(dirname "$dockerfile")" >&2 \
      || fch_die "イメージを組めない: $tag（指紋が合わないときは、Dockerfile の固定の値を確かめる）" 3
  fi
  printf '%s\n' "$tag"
}
