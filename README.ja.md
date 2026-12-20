# proofsniff

English: [README.md](README.md)

Claude Code と Codex で使うスキルです。TLA+ と Lean 4 でコードの中心のロジックから反例を探し、何が破れたか、結果がどこまで確かかをふつうの言葉で伝えます。あなたのリポジトリには書き込みません。

## 中心のロジックを破るまれな順序を見つける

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
    Q{"変わりにくい<br/>並行に動く<br/>中心の部分か<br/>純粋な判定か"}
    Q -- "いいえ" --> PT["プロパティ<br/>テストを使う"]
    Q -- "はい" --> M["モデルにして<br/>全部の順序を<br/>確かめる<br/>（リポジトリの外）"]
    M --> R["反例を<br/>コードの写しで<br/>再現する"]
    R --> E["ふつうの言葉で<br/>説明する<br/>何が壊れたか<br/>なぜか<br/>どれだけ確かか"]
    classDef stop fill:#f6f8fa,stroke:#8c959f,color:#24292f
    classDef step fill:#ddf4ff,stroke:#0969da,color:#0a3069
    classDef out fill:#dafbe1,stroke:#1a7f37,color:#0f5323
    class PT stop
    class M,R step
    class E out
```

モデルと報告は git の外の作業フォルダに置きます。モデル検査で反例が出なかったときは、範囲の中で確かめた結果として伝え、証明とは言いません。手順の全体は [SKILL.md](plugins/proofsniff/skills/proofsniff/SKILL.md)（英語）にあります。

## 本物の不具合を見つけた

| 確かめた所 | 結果 |
|---|---|
| 私たち自身の、Go のジョブの実行部分 | いくつかの反例。どれも本物のコードで再現した |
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

私のコードは、人が見ていない間も AI のエージェントが直し続けています。直しているのは、同時に動くプロセスやロック、再起動を扱う中心の部分です。テストは通っているのに、誰も予想しなかった形で止まることが何度もありました。原因をたどると、行き着くのはまたしてもまれな順序でした。

モデル検査にかけると、その順序は数秒で見つかりました。ところが、検査器が返すのは状態の長い並びです。その並びや証明を読み解くほうが、不具合を直すよりも時間がかかりました。こういうコードを抱えている人の多くは、TLA+ も Lean も学ばないでしょう。

そこで、形式手法の作業は AI に任せ、何が証明できて何が破れたのかをふつうの言葉で返す道具を作りました。形式手法を専門家だけのものにしておきたくありません。並行に動く中心を持つチームなら、専門家を雇わなくてもこの確かさを手にできるようにしたいと考えています。
