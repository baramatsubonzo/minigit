# MiniGit

Gitの内部構造（オブジェクトモデル・インデックス・参照）を学習するための簡易Git実装です。Ruby標準ライブラリのみで動作します。

## 必要環境

- Ruby 3.0 以上

## セットアップ

```bash
bundle install   # テスト実行時のみ必要
```

## 使い方

### リポジトリの初期化

```bash
ruby bin/minigit init
# => Initialized empty MiniGit repository in /path/to/.minigit
```

### ファイルのステージング

```bash
ruby bin/minigit add hello.txt
ruby bin/minigit add file1.txt file2.txt   # 複数ファイル同時追加
```

### コミット

```bash
ruby bin/minigit commit -m "Initial commit"
# => [main a1b2c3d] Initial commit
```

### ログの表示

```bash
ruby bin/minigit log
```

```
commit a1b2c3d4e5f6...
Author: Default User <user@example.com>
Date:   Fri Mar 6 12:00:00 2026 +0900

    Initial commit
```

## author情報のカスタマイズ

環境変数で author/committer 情報を指定できます。

```bash
export MINIGIT_AUTHOR_NAME="Your Name"
export MINIGIT_AUTHOR_EMAIL="you@example.com"
```

## テスト実行

```bash
ruby test/test_init.rb
ruby test/test_add.rb
ruby test/test_commit.rb
ruby test/test_log.rb
```

## ディレクトリ構成

```
minigit/
├── bin/
│   └── minigit              # CLIエントリポイント
├── lib/
│   └── minigit/
│       ├── cli.rb           # コマンドライン引数のパース・ディスパッチ
│       ├── repository.rb    # リポジトリ操作（init, .minigitディレクトリの検出）
│       ├── object.rb        # オブジェクトの読み書き（blob, tree, commit）
│       ├── index.rb         # インデックス（ステージング）の読み書き
│       ├── refs.rb          # HEAD・ブランチ参照の管理
│       └── commit.rb        # コミット生成ロジック
├── test/
│   ├── test_init.rb
│   ├── test_add.rb
│   ├── test_commit.rb
│   └── test_log.rb
├── Gemfile
└── README.md
```

## Gitとの対応関係

| 項目 | 本物のGit | MiniGit |
|------|----------|---------|
| 管理ディレクトリ | `.git/` | `.minigit/` |
| オブジェクト形式 | SHA-1 + zlib | 同じ |
| インデックス形式 | バイナリ | JSON |
| treeのネスト | サブディレクトリ対応 | フラットのみ |
| author設定 | `.gitconfig` | 環境変数または固定値 |

## 内部構造

### オブジェクトモデル

すべてのデータは `.minigit/objects/` にコンテンツアドレッサブルに格納されます。

```
SHA-1 = hash("blob <size>\0<content>")
格納先 = .minigit/objects/ab/cdef1234...
圧縮   = zlib deflate
```

3種類のオブジェクト:

- **blob** — ファイルの内容
- **tree** — ディレクトリ構造（blobへの参照一覧）
- **commit** — スナップショット + author/メッセージ等のメタデータ

### インデックス（ステージングエリア）

`.minigit/index` にJSON形式で保存されます。

```json
{
  "entries": [
    {
      "path": "hello.txt",
      "sha1": "ce013625030ba8dba906f756967f9e9ca394464a",
      "mtime": "2026-03-06T12:00:00+09:00"
    }
  ]
}
```

### 参照

- `.minigit/HEAD` — 現在のブランチを指す (`ref: refs/heads/main`)
- `.minigit/refs/heads/main` — mainブランチが指すコミットのSHA-1
