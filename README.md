# dotfiles

設定ファイルとツールカタログ。環境全体のインストールスクリプトは持たず、何を使っているかを宣言的に管理する。

## 方針

- 設定ファイルの同期: stow でシンボリックリンクを作成
- ツールカタログ: Brewfile がパッケージ一覧を兼ねる
- ツールのインストールは手動 or AI に任せる。個別の設定補助だけを script にする

## 構造

```text
dotfiles/
├── stow/          # ホームディレクトリへ配置する設定
│   ├── nvim/      # Neovim (LazyVim)
│   ├── git/       # gitconfig, gitignore
│   ├── fish/      # Fish shell
│   ├── starship/  # starship のプロンプト
│   ├── shell/     # login zsh / bash と対話 shell の mise 初期化
│   ├── lazygit/   # lazygit (delta 連携)
│   ├── tig/       # tig
│   ├── mise/      # mise global tools (node/go/python/ruby/uv + go tools)
│   ├── bin/       # 自作 CLI (~/.local/bin/cc-ask-dotfiles 等)
│   ├── claude/    # Claude Code 設定 (settings, statusline)
│   ├── codex/     # Codex のユーザー共通指示と profile 設定
│   ├── ghostty/   # Ghostty
│   ├── herdr/     # Herdr
│   ├── yazi/      # Yazi
│   └── .stow-local-ignore
├── .agents/plugins/ # Codex marketplace の定義
├── .claude/skills/ # この repo を編集するときの skill (.agents/skills から symlink)
├── plugins/       # 環境設定に必要な plugin 本体
├── scripts/       # 個別の設定補助コマンド
├── tests/plugin/  # plugin ごとのテスト (配布物には含めない)
├── archive/       # 退役した stow package (tmux)
└── Brewfile       # brew パッケージ一覧 (brew bundle dump --describe で生成)
```

`stow/` 配下の各設定ディレクトリが stow package。
`.agents/`、`.claude/`、`plugins/`、`tests/` はリポジトリ内で管理し、stow しない。

## セットアップ

```bash
# 1. clone
# GHQ_ROOT は fish の設定 (config.fish) で ~/ghq_root にしている。
# fish の設定が入る前は ghq の既定 ~/ghq に clone されるため、明示する
export GHQ_ROOT="$HOME/ghq_root"
ghq get ryosukee/dotfiles

# 2. stow と依存ツールをインストール
brew install stow
brew bundle --file="$(ghq root)/github.com/ryosukee/dotfiles/Brewfile"

# 3. stow と衝突する既存設定を処理する
#    `stow -n -v ...` (手順 4 のコマンドに -n -v を付けた dry run) で衝突を洗い出し、
#    ファイルごとに中身を確認して「置き換え (削除)」「退避」「必要な内容を stow 側へ移す」のどれにするか決める。
#    クリーンな Mac でも ~/.zshrc と ~/.claude/settings.json は既にあることが多い。退避する例:
mv ~/.config/nvim ~/.config/nvim.bak
mv ~/.config/fish ~/.config/fish.bak
mv ~/.config/git/config ~/.config/git/config.bak

mv ~/.zshrc ~/.zshrc.bak
mv ~/.claude/settings.json ~/.claude/settings.json.bak

# 4. symlink を作成
# ~/.codex が無いと stow がディレクトリごと symlink にし、
# Codex が書く config.toml が repo 内に作られるため先に作る
mkdir -p ~/.codex ~/.config
cd "$(ghq root)/github.com/ryosukee/dotfiles"
stow -d stow -t ~ nvim git fish starship shell lazygit tig bin codex mise herdr yazi ghostty
stow --no-folding -d stow -t ~ claude

# mise の global tools をインストール
mise install

# Claude Code と Codex でユーザー共通 skill を共有
/bin/sh scripts/setup-shared-skills.sh

# 5. nvim プラグインをインストール (初回起動で自動)
nvim

# 6. fish プラグインをインストール (fisher 未導入の初回は fisher 自体を取得して実行)
fish -c 'curl -sL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source && fisher update'

# 7. GitHub 認証と commit 署名鍵 (git config は ~/.ssh/id_ed25519_signing.pub で SSH 署名する)
gh auth login -s admin:ssh_signing_key
ssh-keygen -t ed25519 -f ~/.ssh/id_ed25519_signing
gh ssh-key add ~/.ssh/id_ed25519_signing.pub --type signing --title "signing key ($(scutil --get LocalHostName))"
# https remote の認証を gh に任せる。~/.config/git は repo への symlink なので
# gh auth setup-git (共有 config を書き換える) ではなく stow 管理外の config.local に書く
git config --file ~/.config/git/config.local 'credential.https://github.com.helper' ''
git config --file ~/.config/git/config.local --add 'credential.https://github.com.helper' '!gh auth git-credential'
```

Claude Code の端末固有設定と起動引数は、
[Claude Code と Codex を両立するユーザー設定](./docs/ai-agent-environment.md#claude-code-の共有設定と端末固有設定) を参照する。

## ツールカタログ

主要なツールと用途。全量は Brewfile を参照。

### シェル & ターミナル

| ツール | 用途 | インストール |
| --- | --- | --- |
| fish | メインシェル (vi キーバインド) | `brew install fish` |
| starship | プロンプト | `brew install starship` |
| ghostty | ターミナルエミュレータ | `brew install --cask ghostty` |
| direnv | ディレクトリ単位の環境変数 | `brew install direnv` |
| zoxide | cd の高速化 | `brew install zoxide` |

### エディタ

| ツール | 用途 | インストール |
| --- | --- | --- |
| neovim | メインエディタ (LazyVim) | `brew install neovim` |

### Git

| ツール | 用途 | インストール |
| --- | --- | --- |
<!-- markdownlint-disable-next-line MD013 -->
| git-delta | diff/log の pager (行番号, サイドバイサイド, シンタックスハイライト) | `brew install git-delta` |
| lazygit | TUI git クライアント (delta 連携, LazyVim 内蔵) | `brew install lazygit` |
| ghq | リポジトリ管理 (`~/ghq_root/` 配下) | `brew install ghq` |
| gwq | git worktree マネージャ | `brew install d-kuro/tap/gwq` |
| git-graph | ブランチグラフ表示 | `cargo install git-graph` |
| tig | TUI git クライアント | `brew install tig` |
| gitui | TUI git クライアント (Rust) | `brew install gitui` |

### ランタイム管理

| ツール | 用途 | インストール |
| --- | --- | --- |
| mise | 言語ランタイム管理 (Node, Python, Go 等) | `brew install mise` |
| uv | Python パッケージマネージャ | mise (`stow/mise` の global tools) |

`stow/shell` は login zsh・login bash で mise shims を先に選び、対話 shell で mise を activate する。
fresh shell を開いた後、グローバル既定の Go `1.27.1`、Node.js `24.21.0`、golangci-lint `2.11.4` は
`stow/mise` の完全固定版を使う。repository に `.mise.toml` があればその project override が優先するため、
repository command は `mise exec -- <command>` で実行する。Homebrew の Node.js は他 formula の依存として残るが、
通常の `node` を選ぶ PATH の選択元にはしない。

### mise と shell の再構築順序

既存環境をこの構成へ移す場合は、次の順に実行する。

1. `~/.zprofile`、`~/.zshrc`、`~/.bash_profile`、`~/.bashrc`、`~/.profile` の既存の通常ファイルを退避する。既存設定に必要な内容があれば、退避後に `stow/shell` の対応ファイルへ移す。
2. `stow/mise` を配置し、`mise install` で config に固定した Go `1.27.1`、Node.js `24.21.0`、golangci-lint `2.11.4` を導入する。
3. `stow/shell` を配置する。個別に再配置する場合は、`stow -d "$(ghq root)/github.com/ryosukee/dotfiles/stow" -t "$HOME" mise shell` を使う。
4. 新しい zsh、bash、fish それぞれで global version を確認し、feedmarks のように `.mise.toml` を持つ repository では project override も確認する。global では Go `1.27.1` と Node.js `24.21.0`、feedmarks では Go `1.26.8` と Node.js `22.23.3` が返ることを確認する。

```bash
zsh -lic 'mise current && go version && node --version && mise -C /path/to/feedmarks current && mise -C /path/to/feedmarks exec -- go version && mise -C /path/to/feedmarks exec -- node --version'
bash -lic 'mise current && go version && node --version && mise -C /path/to/feedmarks current && mise -C /path/to/feedmarks exec -- go version && mise -C /path/to/feedmarks exec -- node --version'
fish -lic 'mise current; and go version; and node --version; and mise -C /path/to/feedmarks current; and mise -C /path/to/feedmarks exec -- go version; and mise -C /path/to/feedmarks exec -- node --version'
```

5. すべての確認が成功した後だけ、重複する Homebrew Go を `brew uninstall go` で除去する。Homebrew Node.js は依存として残し、mise shims より先に置かない。

### CLI ユーティリティ

| ツール | 用途 | インストール |
| --- | --- | --- |
| bat | cat の代替 (シンタックスハイライト) | `brew install bat` |
| lsd | ls の代替 (アイコン, カラー) | `brew install lsd` |
| fzf | ファジーファインダー | `brew install fzf` |
| yazi | ターミナルファイルマネージャ (Rust, 画像プレビュー対応) | `brew install yazi` |
| fd | find の代替 (yazi のバックエンド) | `brew install fd` |
| ripgrep | grep の代替 (yazi のバックエンド) | `brew install ripgrep` |
| jq | JSON プロセッサ | `brew install jq` |
| yq | YAML/JSON/XML プロセッサ | `brew install yq` |
| imagemagick | 画像処理 | `brew install imagemagick` |
| ffmpeg | 動画処理 (yazi の動画プレビュー) | `brew install ffmpeg` |
| poppler | PDF プロセッサ (yazi の PDF プレビュー) | `brew install poppler` |
| sevenzip | アーカイブ操作 (yazi のアーカイブプレビュー) | `brew install sevenzip` |
| mpv | 動画プレイヤー (yazi から `M` で起動) | `brew install mpv` |

### AI

| ツール | 用途 | インストール |
| --- | --- | --- |
<!-- markdownlint-disable-next-line MD013 -->
| claude-code | Claude Code CLI + VS Code 拡張 | `brew install anthropic/claude-code/claude-code` / VS Code |
| codex | OpenAI のコーディングエージェント | `brew install codex` |

Claude Code と Codex のユーザー設定の管理方針と設定手順は、
[Claude Code と Codex のユーザー設定](./docs/ai-agent-environment.md) に記載している。

dotfiles の marketplace は環境設定に必要な plugin だけを管理する。
対応 CodingAgent は次の 3 種類に分類する。

| 分類 | 意味 |
| --- | --- |
| `Claude Code only` | Claude Code で使う plugin |
| `Codex only` | Codex で使う plugin |
| `Claude Code + Codex` | 両方で動作を検証した plugin |

両方で動作を検証するまでは `Claude Code + Codex` としない。
plugin のテストは配布対象の plugin 本体と分けて `tests/plugin/<plugin名>/` に置き、
Python のテストディレクトリ名では `-` を `_` に置き換える。

### AI エージェントの skill

[skills](https://github.com/vercel-labs/skills) で各エージェントへ配る skill。
コマンド名は `skills` で、実行は `npx skills`。
配線先が 1 つだと共通の置き場を経由せず、
そのエージェントのディレクトリへ実ファイルがコピーされる。

| skill | 用途 | 本体 | インストール |
| --- | --- | --- | --- |
<!-- markdownlint-disable-next-line MD013 -->
| archify | architecture、workflow、sequence、data flow、lifecycle / state diagram を操作可能な HTML Viewer として生成する | skill 同梱 CLI (Node.js 18 以上) | `npx skills add tt-a1i/archify --skill archify -g -a claude-code` |
<!-- markdownlint-disable-next-line MD013 -->
| diffo | ローカルで動く diff レビュー。人間とエージェントが行アンカーで双方向にやり取りする | `npx -y @diffohq/diffo` (インストール不要) | `npx skills add DiffoHQ/diffo --skill diffo -g -a claude-code` |

一覧の確認は `npx skills list -g`、更新は `npx skills update`。
削除は `npx skills remove <name> -g`。

### インフラ & クラウド

| ツール | 用途 | インストール |
| --- | --- | --- |
| terraform | IaC | `brew install terraform` |
| kubernetes-cli | kubectl | `brew install kubernetes-cli` |
| k9s | Kubernetes TUI | `brew install k9s` |
| kubectx | context/namespace 切り替え | `brew install kubectx` |
| cloudflared | Cloudflare Tunnel | `brew install cloudflared` |

## fish のキーバインド・関数

| キー / コマンド | 機能 |
| --- | --- |
| `Ctrl+G` | git branch を fzf で選択して checkout |
| `Ctrl+H` | ghq リポジトリを fzf で選択して cd |
| `Ctrl+T` | git worktree を fzf で選択して cd |
| `Ctrl+R` | コマンド履歴を fzf で検索 |
| `y` | yazi 起動、終了時に yazi 内の cwd に fish を cd |

### シークレット (API キー等)

macOS Keychain に保存し、`~/.config/fish/conf.d/secrets.fish` (stow 管理外) から読み出す。

```bash
# 1. Keychain に保存 (一度だけ)
security add-generic-password -s anthropic-api-key -a $USER -w "sk-ant-..."

# 2. secrets.fish が起動時に読み出す (既にセットアップ済み)
# ~/.config/fish/conf.d/secrets.fish:
#   set -gx ANTHROPIC_API_KEY \
#     (security find-generic-password -s anthropic-api-key -w 2>/dev/null)
```

キーを追加するときは同じパターンで `security add-generic-password` + `secrets.fish` に `set -gx` 行を追加する。

## nvim (LazyVim)

LazyVim ベース。プラグイン構成、キーバインド、ワークフローの詳細は [nvim 設定](./docs/nvim.md) を参照。

主要キーバインド:

| キー | 機能 |
| --- | --- |
| `<Space>gg` | lazygit |
| `<Space>e` | ファイルツリー (snacks explorer) |
| `<Space><Space>` | ファイル検索 |
| `<Space>/` | プロジェクト内 grep |
| `<Space>do` | diffview open |
| `<Space>dc` | diffview close |
| `<Space>Ca` | cc-ask-dotfiles popup (後述) |
| `x` (diffview file tree) | レビュー済み ✓ マークをトグル |

## cc-ask-dotfiles

dotfiles の全ファイルを読み込ませた Claude セッションに対して、fish / nvim float
から横断的な質問を投げるための自作ツール。設定の意図やキーバインドの衝突などを
1 つのセッションから聞ける。

| 起動口 | 呼び方 |
| --- | --- |
| fish | `cc-ask-dotfiles "質問"` (one-shot) または `cc-ask-dotfiles` (対話) |
| nvim | `<Space>Ca` (floating window、`i` で follow-up、`q` で閉じる) |

詳細・仕組み・既知の注意点は [cc-ask-dotfiles](./docs/cc-ask-dotfiles.md) を参照。

## Brewfile の更新

```bash
cd "$(ghq root)/github.com/ryosukee/dotfiles"
brew bundle dump --describe --force --file=Brewfile
```

## 調査資料

- [コーディングエージェントの実行環境とレビュー基盤](./docs/agent-tooling-research.html) (2026-09-01)
    - herdr と orca の local / remote 4 構成の比較、orca SSH モードの実像、orca が Claude Code に入れる hook、
      herdr のリッチ UI 拡張余地、diff レビューで人間とエージェントがどこまで対話できるか
    - 結論: 当面は herdr local と orca local の並行利用を続け、diffo だけ導入を検討する
