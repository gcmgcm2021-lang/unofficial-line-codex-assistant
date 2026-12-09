**繁體中文** ｜ [English](README.en.md) ｜ [日本語](README.ja.md)

# Unofficial LINE Codex Assistant

讓 Codex 幫你看 LINE 訊息、回訊息。要送出的每一則，都會先給你看過，你說好才送。

> **這不是 LINE 或 OpenAI 官方的東西。** 用這種方式連 LINE，帳號有可能被限制或停用，**建議先拿不重要的帳號試**。
>
> **測試中**：在真正的 Codex 上還沒從頭到尾跑過，遇到問題請回報。

**導覽**：[安裝](#用-codex-雲端使用)｜[架構](#運作架構)｜[自己調整](#自己調整)｜[安全](#安全自我檢查)｜[技術參考](docs/reference.md)

## 用 Codex 雲端使用

**準備**：一台電腦裝 Chrome、ChatGPT 付費帳號（Plus 以上，免費版沒有 Codex 雲端任務）、[ChatGPT 桌面版](https://chatgpt.com/download)，並照[這份說明](https://help.openai.com/zh-hant/articles/20001277)裝好 ChatGPT 的 Chrome 擴充功能（桌面版「設定 > Computer Use」選 Chrome 安裝，看到「Manage」就好），用來幫你點設定畫面。沒有 GitHub 帳號沒關係，安裝時會帶你申請。

**為什麼要複製到自己的 GitHub**：這樣你可以自己調整 Codex 的做事規則，也能自己決定什麼時候更新。原作者改了程式，要等你按「Sync fork」才會換成新版，不會被偷偷換掉。複製出來的專案是公開的，不過 LINE 登入資料和訊息不會放進去，只留在當次任務的雲端主機上。

**1. 安裝**：在 ChatGPT 桌面版開一個 Work 對話，輸入 `@Chrome` 選你的 Chrome，再貼上下面這段送出。

```text
幫我安裝 Unofficial LINE Codex Assistant。每次要按確認之前先跟我說；遇到要填 Email、密碼、驗證碼或真人驗證，就停下來讓我自己填。
1. 打開 https://github.com 。我沒帳號就開 https://github.com/signup 讓我申請；沒登入就讓我登入。
2. 打開 https://github.com/LightChang/unofficial-line-codex-assistant ，從 Fork 按鈕旁邊的清單看我是不是複製過了。複製過就用那個，畫面說版本比較舊的話按「Sync fork」更新；沒複製過就按「Fork」複製到我的 GitHub，名字不要改。
3. 打開 https://chatgpt.com/codex 。叫我連結 GitHub 就照畫面做，權限選「Only select repositories」，只勾剛剛複製的 unofficial-line-codex-assistant。
4. 到 Codex 的環境設定（Environments）。已經有 line-assistant 就直接跳到第 7 步；沒有就建立新環境（Create environment），名稱填 line-assistant，存放庫選 unofficial-line-codex-assistant。
5. 網路設定：關掉「Enable all public internet access」，打開套件管理工具（package managers），在「Additional allowed domains」一行一個加入下面 10 個：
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
6. 環境變數不用填。HTTP Previews 加入 3789（之後用來打開登入網頁）。儲存後按「Publish」發布環境。
7. 用 line-assistant 環境開一個新任務，送出「請照這個專案的 AGENTS.md 幫我設定 LINE」。看到 Codex 開始做就好，後面我自己來。
```

**2. 登入 LINE**：照 Codex 說的，在電腦上從任務的 **HTTP Previews** 打開 **3789** 的網頁，按「產生登入 QR code」，用手機 LINE 掃**電腦螢幕**上的 QR 碼（截圖掃不了）；要輸入 PIN 碼時，PIN 碼就顯示在那個網頁上。登入好了回 Codex「登入好了」。掃之前建議先做一次〈[安全自我檢查](#安全自我檢查)〉。

**之後要用**：到 chatgpt.com/codex 用 `line-assistant` 環境開新任務就好。每開一個新任務都要重掃一次 QR 碼。有新版時，到 GitHub 上你複製的專案按「Sync fork」。

不想裝擴充功能、想自己一步步設定，看[這份說明](docs/codex.md)。

## 運作架構

```mermaid
flowchart LR
    GitHub["GitHub<br/>你複製的專案"] -->|程式和規則| Task
    subgraph Task["Codex 雲端主機"]
        Codex["Codex"] <-->|讀訊息、發訊息| Service["LINE 連線程式"]
    end
    Service <-->|只連 LINE| LINE["LINE"]
```

- **GitHub**：放程式，還有 Codex 的做事規則（`AGENTS.md`）。雲端主機跑的是你 GitHub 上的專案。
- **Codex 雲端主機**：Codex 跟 LINE 連線程式裝在同一台雲端主機，Codex 讀訊息、發訊息都透過這支程式。主機只連得到 LINE，另外就是安裝時要用的網站。
- **LINE**：程式是用你的 LINE 帳號登入，訊息一樣經過 LINE 收發。
- Codex 讀過的訊息會送到 OpenAI 處理。不想讓 Codex 看的聊天室，就不要叫它讀。

## 自己調整

想讓 Codex 換個做法，直接在任務裡講就好，像是「回覆不要加 emoji」「每次先整理哪些訊息還沒回」。叫它把規則改進 `AGENTS.md`，改好後按「Create PR」（建立 PR），打開那個網址按「Merge pull request」，之後開的新任務就會照新的做。

你的專案是公開的，規則裡不要寫群組名稱、人名這類私人資料。「送出前要先給你看」這類保護你的規則也不要拿掉。

## 安全自我檢查

這個專案會碰到你的 LINE 帳號，別只看說明就相信。開好任務、**掃 QR 碼之前**，先把這段傳給 Codex：

```text
登入 LINE 之前，幫我實際檢查這個專案的程式，不要只看說明文件：
1. 程式會把資料傳到哪些網站？除了 LINE 和這台主機本身，還有沒有傳去別的地方？
2. LINE 登入資料、訊息內容、QR 碼、PIN 碼，會不會被存起來、上傳，或傳到別的地方？
3. 每個任務開始時要跑的啟動程式（scripts/codex-start.sh），實際做了哪些事？
4. 程式用到的外部元件，版本有沒有鎖定？有沒有已知的嚴重漏洞？
5. 最近改了哪些地方？有沒有可疑的？
有問題就列出來並附上證據；沒問題的話，告訴我你查了哪些檔案、做了哪些檢查。
```

## 安全須知

- LINE 登入資料就等於你的 LINE 帳號，不要給任何人。
- 雲端主機只連得到 LINE 和安裝時要用的網站，但沒有完全隔開：那些網站裡也有其他套件和程式碼網站，Codex 本身和你在 ChatGPT 開的其他連接器也不受這個限制。
- 「送出前要先給你看」這類規則是寫給 Codex 的；Codex 沒有能擋住特定指令的權限設定。程式本身會強制：每則訊息都要先預覽、拿到一次性確認碼才送得出去。
- 發現問題請照[安全政策](SECURITY.md)私下通報。
