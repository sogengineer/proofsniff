# formal-counterexample-hunt

形式手法（TLA+ と Lean 4）で、対象のリポジトリの**外**の作業フォルダから反例を炙り出す、Claude Code のスキル（マーケットプレイスのプラグイン）です。Codex でも使えます。

- 対象のリポジトリは読むだけで、書きません。仕様・試験・出力は、どれも作業フォルダの中に置きます。
- TLA+ は TLC をコンテナ（Docker）で回します。Lean 4 は手元の elan か、コンテナで回します。
- 反例が出たら、写した実物のコードの試験で再現を確かめ、プロパティテストとして持ち帰る案までを出します。

```mermaid
flowchart LR
  A[0 使う場面か] -->|変わりやすい物| P[プロパティテストを勧めて終える]
  A -->|外との境い目| X[本物を動かす試しを勧めて終える]
  A -->|並行のコア・変わりにくい純粋な決め| W[1 作業フォルダを対象の外に作る]
  W --> S[2 守るべき性質を書き出す]
  S -->|並行のコア| T[3 TLA+ の仕様を TLC で全状態の検査]
  S -->|純粋な決め| L[4 Lean で定理と反例探し]
  T --> R[5 実物のコードで再現を確かめる]
  L --> R
  R --> B[6 持ち帰る案 / 7 報告]
```

手順の細目は [SKILL.md](plugins/formal-counterexample-hunt/skills/formal-counterexample-hunt/SKILL.md) にあります。

## 使う場面の線引き

| 物 | 例 | 確かめ方 |
|---|---|---|
| 変わりにくい並行のコア | ロック、OS のプロセス、記録の追記と読み直し、答えの受け渡し、上限、起こし直し、フェンシングトークン | TLA+ の仕様1本。同じ性質をプロパティテストでも毎回 |
| 純粋な決め（入出力が無く、入力から答えが1つに決まる計算）のうち、段階を2つ続けて中身が変わらなかった物だけ | 次の状態を決める関数、上限に当たったかの判定、古いフェンシングトークンを拒む判定 | Lean |
| 変わりやすい物 | 並び、判定の中身、文、画面 | 形式手法を使わない。プロパティテスト（rapid など）と通しの筋書き |
| 外との境い目 | git、GitHub、OS、CLI | 形式手法を使わない。本物を動かす試し |

形式手法を、直しのたびの証明には使いません。直しのたびに仕様を足すと、仕様と証明が膨らみ、直しより守りの手入れのほうが重くなるからです。仕様は並行のコアに1本だけ置きます。

## 要るもの

| 物 | 要るか | 使う所 |
|---|---|---|
| Docker | 要る | TLC のコンテナ。Lean をコンテナで回すときも |
| elan（Lean のツールチェーン管理） | 任意 | 手元で Lean を回すとき。無ければコンテナを使う |
| git | 要る | 作業フォルダが git のリポジトリの中でないかを確かめる |

コンテナの版は固定しています。

| コンテナ | 固定している物 |
|---|---|
| TLC（`tools/tla/Dockerfile`） | 土台の JRE の digest、tla2tools.jar の版（1.7.4）と sha256 |
| Lean（`tools/lean/Dockerfile`） | 土台の Debian の digest、elan の版（4.5.0）と sha256。Lean の版は作業フォルダの `lean-toolchain` から渡す（固定の版だけ受ける）。Lean 本体の配布物と、追加の Debian の包みの sha256 は、まだ固定していない |

Lean のコンテナは、初回に Lean のツールチェーンを取り込むので、時間とディスクを食います。手元に elan があれば、手元の道を使ってください。

## 入れ方

### Claude Code（マーケットプレイスとして足す）

```sh
claude plugin marketplace add sogengineer/formal-counterexample-hunt
claude plugin install formal-counterexample-hunt@formal-counterexample-hunt
```

非公開のリポジトリなので、`gh auth login` などで GitHub に入れる状態にしてから足します。手元に写しがあれば、`claude plugin marketplace add <写しのフォルダ>` でも足せます。

### Codex（skills/ を置く）

道具（`tools/`）と雛形（`templates/`）は、スキルのフォルダから2つ上にあります。写すと道具が見つからなくなるので、写しではなく**シンボリックリンク**で置きます。

```sh
git clone https://github.com/sogengineer/formal-counterexample-hunt.git ~/src/formal-counterexample-hunt
mkdir -p ~/.codex/skills
ln -s ~/src/formal-counterexample-hunt/plugins/formal-counterexample-hunt/skills/formal-counterexample-hunt \
      ~/.codex/skills/formal-counterexample-hunt
```

## 見本の回し方

見本は、ロックとフェンシングトークンで「記録から見て、1つのレーンで生きている実行は多くて1つ」を守る題材です（`plugins/formal-counterexample-hunt/examples/lane-fencing/`）。リースは持ち主の知らないうちに切れるので、持ち主のつもりで動いている実行は2つになりえます。だから性質は記録の側で言います: 新しい番号の実行が書いた後に、古い番号の実行の書き込みは入らない（`NoStaleWrite`）。

| 物 | 中身 | 期待 |
|---|---|---|
| `tla/LaneBroken.tla` | わざと穴がある。記録の側が番号を見ずに書き込みを受ける | TLC が反例を出す: a が番号1を取る → リースが切れる → b が番号2を取る → b が書く → a が古い番号で書く |
| `tla/LaneFixed.tla` | 直した。受けた最大の番号より古い番号を拒み、拒まれた実行は止まる | TLC が通る（安全と活性の両方） |
| `lean/` | 記録の側の判定を Lean に写し、「受けた番号の並びは減らない」を定理にした（決めは `Fence/Basic.lean`、定理は `Fence/Props.lean`） | `lake build` が通り、反例探しは穴のある判定でだけ反例を出す |

```sh
plugins/formal-counterexample-hunt/tools/run-examples.sh
```

`$TMPDIR` の下に新しい作業フォルダを作り、見本を写して、TLC（Docker）と Lean（手元の elan、無ければコンテナ）で回し、期待どおりかを出します。Lean をコンテナで回すときは `FCH_LEAN=container` を付けます。

## 道具

| 道具 | 使い方 |
|---|---|
| `tools/new-workdir.sh [<場所>]` | 作業フォルダを作り、雛形を写す（git のリポジトリの中なら断る） |
| `tools/tlc.sh <作業フォルダ> <仕様.tla> [<cfg>]` | TLC をコンテナで回す。動いている TLC・ほかの重い検査があれば断る。状態の数・深さ・反例の並びを出す |
| `tools/lean.sh <Lean のフォルダ> [build \| exe <名前> \| clean]` | `lake` を手元の elan（`lean-toolchain` の版を明示）か、コンテナで回す |
| `tools/run-examples.sh` | 見本を回して確かめる |

決まりは [AGENTS.md](AGENTS.md) にあります。
