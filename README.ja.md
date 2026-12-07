[繁體中文](README.md) ｜ [English](README.en.md) ｜ **日本語**

# Unofficial LINE Codex Assistant

Codex に LINE のメッセージ管理を任せられます。OpenAI Codex のクラウドタスクでチャットの検索、メッセージの読み取り、返信の下書きを行い、送信はすべてあなたが確認してからです。自分のコンピューターで LINE の Web クライアントとして使うこともできます。

> **非公式プロジェクト**であり、LINE および OpenAI とは関係ありません。非公式の LINE API を使用しているため、アカウントの制限や停止につながる可能性があります。**まずサブアカウントで試してください**。
>
> **テスト中**：Codex クラウドでの流れは、実際の Codex ではまだ通しで試していません。[docs/codex.md](docs/codex.md) の「尚未實測」（未検証）の部分を参照してください。

**クイックナビ**：[Codex クラウドで使う](#codex-クラウドで使う)｜[セキュリティの自己チェック](#セキュリティの自己チェックログイン前に一度推奨)｜[機能](#機能)｜[自分のコンピューターで実行する](#自分のコンピューターで実行する)｜[セキュリティ上の注意](#セキュリティ上の注意)｜[技術リファレンス](docs/reference.ja.md)｜[セキュリティポリシー](SECURITY.md)

## Codex クラウドで使う

自分のコンピューターは不要です。[chatgpt.com/codex](https://chatgpt.com/codex) のクラウドタスクで、Codex がチャットの検索、メッセージの読み取り、返信の下書きを行います（送信はすべて、あなたが確認してからです）。ChatGPT の有料プラン（Plus 以上）が必要です。

1. このリポジトリを自分の GitHub アカウントに **Fork** します。
2. Codex で環境を作成し、リポジトリに fork を選びます。ネットワーク：「Enable all public internet access」をオフにし、パッケージマネージャーをオンにして、「Additional allowed domains」に次の 10 行を追加します（完全なホスト名。`npm.jsr.io` はインストールに必須）。保存して Publish します。

   ```
   npm.jsr.io
   legy.line-apps.com
   obs.line-apps.com
   gw.line.naver.jp
   gf.line.naver.jp
   access.line.me
   api.line.me
   obs.line-scdn.net
   stickershop.line-scdn.net
   profile.line-scdn.net
   ```

3. その環境で新しいタスクを開き、「LINE を設定して」と送ります。Codex がインストール、ビルド、サービスの起動を自分で行います。
4. Codex が返信にテキストで描いた QR コードを貼ったら、**パソコン**で表示し、スマートフォンの LINE でその画面を読み取ります（LINE はスマートフォンのスクリーンショットやアルバムから選んだ画像でのログインを受け付けません）。読み取ったら「読み取った」と返信します。PIN が必要なときは Codex が知らせます。

同じタスクでは再読み取りは不要です。新しいタスクごとに一度読み取ります。

**更新**：GitHub の fork のページで **Sync fork** を押します。以後の新しいタスクは新しい版を使います。

詳細、注意事項、上級者向け設定は [docs/codex.md](docs/codex.md)（繁體中文）を参照してください。

## セキュリティの自己チェック（ログイン前に一度推奨）

このプロジェクトはあなたの LINE アカウントを扱うため、この README だけを信用しないでください。タスクを開いたら、**QR コードを読み取る前に**次の文を Codex に送り、コードを実際に調べてもらいます：

```text
LINE にログインする前に、README の説明を引用するのではなく、ツールを使ってこのリポジトリを実際に調べてください：
1. src、web、scripts、package.json はどの URL に接続しますか？LINE のドメインとローカルの 127.0.0.1 以外に、データを送っている場所はありますか？
2. session.json（ログイン情報）、メッセージ内容、QR コードや PIN が、ログ、ファイル、git、その他の場所に書き込まれたり送られたりしませんか？
3. 起動スクリプト（scripts/codex-start.sh）と npm のインストールは実際に何を実行しますか？依存パッケージに install スクリプトはありますか？
4. 依存パッケージのバージョンはすべて固定されていますか？npm audit を実行し、high 以上の脆弱性はありますか？
5. 最近の commit は何を変更しましたか？怪しい点はありますか？
見つかった問題を根拠とともに挙げてください。問題がなければ、調べたファイルと実行したコマンドを説明してください。
```

もう一つの保護：「Codex クラウドで使う」のとおりに設定した環境は、上記のホストとパッケージマネージャーしか許可しないため、コードが接続できる範囲を大きく狭めます。ただし完全な隔離ではありません。パッケージマネージャーの既定リストには他のパッケージやコードホスティングのドメインも含まれます。問題を見つけたら [SECURITY.md](SECURITY.md) に従って非公開で報告してください。

## 機能

- **Codex による代理操作**：チャットの検索、最近のメッセージの読み取り、未読の確認、返信の下書きを行い、あなたの確認後に送信します。読み取っても既読は送りません。
- **Web クライアント**：QR ログイン、チャットと友だちの一覧、リアルタイム・履歴メッセージ、テキスト／画像／動画／スタンプの送信、受信した画像／GIF／動画／音声の埋め込み表示、既読と未読、@ メンション、返信、リアクション、送信取消、メッセージ検索、デスクトップ通知、モバイル表示、PWA としてのインストール。
- **ボット API**（`/api/ws`、既定では無効）と**ターミナル CLI**。

各機能の詳しい動作と制限は[技術リファレンス](docs/reference.ja.md)を参照してください。

## 自分のコンピューターで実行する

Node.js **≥ 22** と npm が必要です。

```sh
git clone https://github.com/<あなたのアカウント>/unofficial-line-codex-assistant.git
cd unofficial-line-codex-assistant
./linejs.sh start        # Windows：.\linejs.ps1 start。フォアグラウンドで動くので、下のコマンドは別のターミナルで。必要に応じて自動でインストール・ビルドします
```

`http://127.0.0.1:3789` を開き、「產生登入 QR code」（ログイン用 QR コードを生成）を押して、スマートフォンの LINE で読み取り、画面の PIN を入力します。

```sh
./linejs.sh stop         # サービスを停止
./linejs.sh restart      # 再起動
./linejs.sh login        # ターミナルに表示した QR コードでログイン（サービス起動中のみ）
./linejs.sh logout       # ログアウトしてローカルのログイン情報を削除
./linejs.sh help         # 使い方を表示
```

自分のコンピューター上の Codex（または AGENTS.md を読む他のエージェント）からも `node scripts/agent.mjs` で操作できます。ルールは [AGENTS.md](AGENTS.md)（繁體中文）を参照してください。設定、ボット API、CLI は[技術リファレンス](docs/reference.ja.md)にあります。

## セキュリティ上の注意

- `session.json`（ログイン情報）は LINE アカウント全体の認証情報です。権限 `600` で保存し、コミットや共有をしないでください。
- ボット API を有効にすると `config.yaml` に平文の Token が含まれます。こちらもコミットや共有をしないでください。
- サービスは既定で `127.0.0.1` だけで待ち受けます。Web 画面にはパスワードがないため、待ち受けアドレスを変更すると、そこに接続できる人があなたの LINE を操作できます。
- クラウド利用時の注意は [docs/codex.md](docs/codex.md)（繁體中文）、脆弱性の報告方法は [SECURITY.md](SECURITY.md) を参照してください。

## 開発とライセンス

エンジニアリングとセキュリティの規約は [AGENTS.md](AGENTS.md)（繁體中文）を参照してください。

本プロジェクトは [LINE.js](https://github.com/JS-PACKAGE/LINE.js) を改変したもので、**Apache-2.0** で提供され、ルートの [LICENSE](LICENSE) が優先されます。変更内容は [NOTICE](NOTICE) を参照してください。使用しているパッケージ **@evex/linejs** と **@evex/linejs-types** は **MIT** で、本作品とは独立したライセンスです。詳しくは[上流のライセンス](https://github.com/evex-dev/linejs/blob/v3.5.0/LICENSE)を参照してください。npm／JSR パッケージは公開しません。
