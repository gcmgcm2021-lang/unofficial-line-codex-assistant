**繁體中文** ｜ [English](README.en.md) ｜ [日本語](README.ja.md)

# Unofficial LINE Codex Assistant

讓 Codex 幫你管理 LINE 訊息：在 OpenAI Codex 雲端任務裡查聊天室、讀訊息、擬回覆，每則都要你確認才發送。也可以在自己的電腦當 LINE 網頁客戶端使用。

> **非官方專案**，與 LINE 及 OpenAI 皆無關聯。本作品使用非官方 LINE API，可能造成帳號限制或封鎖，**建議先用次要帳號試用**。
>
> **測試中**：Codex 雲端的流程還沒在真正的 Codex 上完整跑過，見 [docs/codex.md](docs/codex.md) 標「尚未實測」的部分。

**快速導覽**：[用 Codex 雲端使用](#用-codex-雲端使用)｜[安全自我檢查](#安全自我檢查建議登入前做一次)｜[功能](#功能)｜[在自己的電腦執行](#在自己的電腦執行)｜[安全須知](#安全須知)｜[技術參考](docs/reference.md)｜[安全政策](SECURITY.md)

## 用 Codex 雲端使用

不用自己的電腦，在 [chatgpt.com/codex](https://chatgpt.com/codex) 的雲端任務讓 Codex 幫你查聊天室、讀訊息、擬回覆（每則都要你確認才發送）。需要 ChatGPT 付費方案（Plus 以上）。

1. **Fork** 這個 repo 到你的 GitHub 帳號。
2. 在 Codex 建立環境，存放庫選你的 fork。網路：關掉「Enable all public internet access」、打開套件管理工具，在「Additional allowed domains」加入下面 10 行（要完整主機名，`npm.jsr.io` 是安裝必需的）。儲存並 Publish。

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

3. 用這個環境開新任務，傳「幫我設定 LINE」。Codex 會自己安裝、建置、啟動服務。
4. Codex 在回覆裡貼出文字畫的 QR code 時，要在**電腦**上看，拿手機 LINE 掃電腦螢幕（LINE 不接受手機截圖或從相簿選圖登入）。掃完回「掃好了」；有 PIN 時 Codex 會告訴你。

同一個任務之後不用再掃；每開新任務要重掃一次。

**更新**：在 GitHub 你的 fork 頁面按 **Sync fork**，之後新開的任務就用新版。

詳細說明、注意事項與進階設定見 [docs/codex.md](docs/codex.md)。

## 安全自我檢查（建議登入前做一次）

這個專案會碰到你的 LINE 帳號，不用只相信這份 README。開好任務、**還沒掃 QR 之前**，把下面這段傳給 Codex，請它實際查程式碼：

```text
在我登入 LINE 之前，請用你的工具實際檢查這個 repo，不要只引用 README 的說法：
1. src、web、scripts、package.json 會連到哪些網址？除了 LINE 的網域與本機 127.0.0.1，有沒有把資料送到別的地方？
2. session.json（登入資料）、訊息內容、QR 與 PIN 會不會寫進日誌、檔案、git，或傳到其他地方？
3. 啟動腳本（scripts/codex-start.sh）與 npm 安裝過程實際會執行什麼？依賴有沒有 install 腳本？
4. 依賴版本是否都釘選？執行 npm audit，有沒有 high 以上的漏洞？
5. 最近的 commit 改了什麼，有沒有可疑的地方？
列出發現的問題與證據；沒有問題的話，說明你查了哪些檔案、跑了哪些指令。
```

另一層保護：照〈用 Codex 雲端使用〉設定的環境，網路只允許上面的主機與套件管理工具，大幅縮小程式能連的範圍；但這不是完全隔離：套件管理工具的預設清單也包含其他套件與程式碼託管網域。發現問題請依 [SECURITY.md](SECURITY.md) 私下回報。

## 功能

- **Codex 代操作**：查聊天室、讀最近訊息、查未讀、擬回覆並經你確認後發送。讀訊息不會送已讀。
- **網頁客戶端**：QR 登入、聊天與好友清單、即時與歷史訊息、文字／圖片／影片／貼圖發送、收到的圖片／GIF／影片／語音內嵌顯示、已讀與未讀、@ 提及、回覆、回應、收回、訊息搜尋、桌面通知、手機版面、可安裝為 PWA。
- **機器人 API**（`/api/ws`，預設關閉）與**終端機 CLI**。

各功能的詳細行為與限制見[技術參考](docs/reference.md)。

## 在自己的電腦執行

需要 Node.js **≥ 22** 與 npm。

```sh
git clone https://github.com/<你的帳號>/unofficial-line-codex-assistant.git
cd unofficial-line-codex-assistant
./linejs.sh start        # Windows：.\linejs.ps1 start；前景執行，下面的指令請另開終端機；缺依賴或尚未建置時會自動補齊
```

開啟 `http://127.0.0.1:3789`，按「產生登入 QR code」，用手機 LINE 掃描並輸入畫面上的 PIN。

```sh
./linejs.sh stop         # 停止服務
./linejs.sh restart      # 重新啟動
./linejs.sh login        # 在終端機顯示 QR code 登入（服務需已啟動）
./linejs.sh logout       # 登出並清除本機登入資料
./linejs.sh help         # 顯示用法
```

在本機的 Codex（或其他讀 AGENTS.md 的 agent）也能用 `node scripts/agent.mjs` 代操作，規則見 [AGENTS.md](AGENTS.md)。設定、機器人 API 與 CLI 見[技術參考](docs/reference.md)。

## 安全須知

- `session.json`（登入資料）等同你整個 LINE 帳號的憑證：權限 `600`、不提交、不分享。
- 啟用機器人 API 後，`config.yaml` 內含明文 Token，同樣不提交、不分享。
- 服務預設只監聽 `127.0.0.1`。網頁沒有帳號密碼，把監聽位址改成其他位址，等於讓能連到該位址的人操作你的 LINE。
- 雲端使用的注意事項見 [docs/codex.md](docs/codex.md)；漏洞回報方式見 [SECURITY.md](SECURITY.md)。

## 開發與授權

工程與安全規範見 [AGENTS.md](AGENTS.md)。

本專案修改自 [LINE.js](https://github.com/JS-PACKAGE/LINE.js)，採 **Apache-2.0**，以根目錄 [LICENSE](LICENSE) 為準，修改內容見 [NOTICE](NOTICE)。使用的套件 **@evex/linejs** 與 **@evex/linejs-types** 採 **MIT**，其授權獨立於本作品，詳見[上游授權](https://github.com/evex-dev/linejs/blob/v3.5.0/LICENSE)。不發布 npm／JSR 套件。
