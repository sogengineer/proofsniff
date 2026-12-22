# proofsniff

English: [README.md](README.md)

Claude Code と Codex で使うスキルです。TLA+ と Lean 4 でコードの中心のロジックから反例を探し、何が破れたか、結果がどこまで確かかをふつうの言葉で伝えます。あなたのリポジトリには書き込みません。

## コアロジックの反例を見つける

```mermaid
sequenceDiagram
    autonumber
    participant A as 実行 A
    participant L as ロック（期限つき）
    participant B as 実行 B
    participant S as 保存先
    A->>L: ロックを取る（番号1）
    Note over A: A が止まる（遅いディスク・GC など）
    Note over L: ロックの期限が切れる
    B->>L: ロックを取る（番号2）
    B->>S: 番号2で書く
    A->>S: 番号1で書く
    Note over S: 新しい書き込みの後に、古い書き込みが入る。<br/>テストではまず当たらない順序。<br/>モデルの検査なら数秒で見つかる。
```

## TLA+ と Lean を Docker で回す

| 部分 | 役目 |
|---|---|
| TLC | 小さな範囲のすべての順序を調べる |
| Lean 4 | ある主張がすべての入力で成り立つことを証明する |
| Docker | 両方を、ネットワークを切って動かす |

## あなたのリポジトリは読むだけ

```mermaid
flowchart LR
    Q1{"変わりにくい<br/>中心の部分で<br/>出来事の順序や<br/>途中の停止が<br/>効くか"}
    Q2{"変わりにくい<br/>純粋な判定で<br/>入力に上限が<br/>ないか"}
    Q1 -- "はい" --> M["TLA+<br/>モデルにして<br/>全部の順序を<br/>確かめる<br/>（リポジトリの外）"]
    Q1 -- "いいえ" --> Q2
    Q2 -- "はい" --> L["Lean<br/>全部の入力について<br/>証明する<br/>（リポジトリの外）"]
    Q2 -- "いいえ" --> PT["テストを使う<br/>全入力・プロパティ<br/>テスト・実物"]
    M --> R["結果を<br/>コードの写しで<br/>確かめる"]
    L --> R
    R --> E["ふつうの言葉で<br/>説明する<br/>何が壊れたか<br/>なぜか<br/>どれだけ確かか"]
    classDef stop fill:#f6f8fa,stroke:#8c959f,color:#24292f
    classDef step fill:#ddf4ff,stroke:#0969da,color:#0a3069
    classDef out fill:#dafbe1,stroke:#1a7f37,color:#0f5323
    class PT stop
    class M,L,R step
    class E out
```

モデルと報告は git の外の作業フォルダに置きます。モデル検査で反例が出なかったときは、範囲の中で確かめた結果として伝え、証明とは言いません。手順の全体は [SKILL.md](plugins/proofsniff/skills/proofsniff/SKILL.md)（英語）にあります。

## 見つけた不具合の例

| 確かめた所 | 結果 |
|---|---|
| 個人プロジェクトの、Go のジョブの実行部分 | いくつかの反例。どれも本物のコードで再現した |
| 同梱の見本、フェンシングトークンを使うロック | 穴のあるモデルで、5手の反例。[報告](plugins/proofsniff/examples/lane-fencing/report.ja.md)を参照 |

## 入れ方

```sh
# Claude Code
claude plugin marketplace add sogengineer/proofsniff
claude plugin install proofsniff@proofsniff

# Codex。スキルは2つ上のフォルダの道具を使うので、写さずにリンクで置く
git clone https://github.com/sogengineer/proofsniff.git ~/src/proofsniff
mkdir -p ~/.codex/skills
ln -s ~/src/proofsniff/plugins/proofsniff/skills/proofsniff ~/.codex/skills/proofsniff

# 見本を回す（Docker が要る）
plugins/proofsniff/tools/run-examples.sh
```

## 作った理由

人が自然言語で設計したシステムは、あらゆるパターンを網羅しているとは限りません。漏れは実装のときにも気づかれず、そのままバグになることがあります。条件のマトリックスを組んでも、十分とは言えません。

形式手法を使えば、その漏れを機械で探せます。モデル検査は決めた範囲のすべての順序を調べ、証明はすべての入力で成り立つことを示します。ただし、TLA+ や Lean を学ぶには長い時間がかかり、実務では割に合わないことが多くありました。そこで最近は、仕様や証明を AI に書かせるやり方が出てきました。

しかし、形式手法は使う場面を間違えると、AI に書かせても問題が残ります。実際私は状態が多すぎる所にかけ、検査が終わりませんでした。変更の多いロジックにかけると、コードが変わるたびにモデルが古くなり、保ち続ける手間が得られるものを上回ります。

こうした問題を解くために、このスキルを作りました。スキルがするのは次のことです。

- 形式手法を使う場面を先に決めます。対象は、変わりにくい、並行に動く中心の部分と、純粋な判定だけです。それ以外にはプロパティテストを勧めます。
- モデルと検査は、リポジトリの外の作業フォルダとコンテナで回します。あなたのリポジトリに、保守する物を増やしません。
- 見つけた反例は、コードの写しで再現し、本物かどうかを確かめます。
- 何が証明できて何が破れたか、結果がどこまで確かかを、ふつうの言葉で返します。

このスキルが、あなたのプロジェクトの役に立てば幸いです。
