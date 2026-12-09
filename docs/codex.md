# 在 Codex 雲端任務使用 Unofficial LINE Codex Assistant

不用自己的電腦：在 [chatgpt.com/codex](https://chatgpt.com/codex) 開一個雲端任務，Codex 會在那台雲端主機上跑這個服務，幫你查聊天室、讀訊息、擬回覆（每則都要你確認才發送）。

> 本作品使用非官方 LINE API，可能造成帳號限制或封鎖。`session.json`（登入資料）等同你整個 LINE 帳號的憑證，不要分享給任何人。
>
> Codex 雲端任務需要 ChatGPT 付費方案（Plus 以上）；免費版沒有。
>
> **狀態**：安裝、建置、測試與網路設定已在模擬 Codex 的環境（Node 22、只放行指定主機名的代理）驗證過；以下標「尚未實測」的步驟還沒在真正的 Codex 雲端跑過。

## 第一次設定

兩種方式擇一：

- **ChatGPT 的 Chrome 擴充功能一次做完（建議，不會用 GitHub 也可以）**：在 ChatGPT 桌面版的 Work 對話輸入 `@Chrome`，把 [README〈用 Codex 雲端使用〉](../README.md#用-codex-雲端使用)裡的指令貼上送出。它會帶你註冊或登入 GitHub、fork、連結 GitHub、建立下面的環境，最後開好新任務並傳出「幫我設定 LINE」。需要輸入 Email、密碼、驗證碼時它會停下來讓你自己填。
- **自己設定**：照下面兩步。

### 1. Fork 這個 repo

在 GitHub 按 **Fork**，複製一份到你自己的帳號。登入資料不會進 repo（`session.json` 列在 `.gitignore`）。

### 2. 建立 Codex 環境

在 Codex 建立新環境（Create environment），名稱自訂（例如 `line-assistant`），存放庫選你的 fork。找不到時依畫面提示連結 GitHub，授權時選「Only select repositories」，只勾這個 fork 就好，不用授權全部存放庫。

- **網路**：關掉 **Enable all public internet access**，打開套件管理工具（package managers），在 **Additional allowed domains** 加入下面 10 行。Codex 要完整主機名，`*.` 萬用字元不適用；`npm.jsr.io` 是安裝必需的（有 4 個套件從那裡下載，套件管理工具的預設清單沒有它）。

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

- **安裝腳本**（Install script / Setup script）：`npm ci && npm run build`。不填也可以，任務開始時 Codex 會依 AGENTS.md 執行 `sh scripts/codex-start.sh` 補齊。
- **環境變數**不用填（進階用法見〈不想每次掃 QR〉）。
- **HTTP Previews**：加入 `3789`，之後用來打開登入網頁。
- 儲存並 **Publish**。

少了網路這一步，安裝會在 `npm.jsr.io` 失敗，或服務啟動後連不到 LINE。

## 每次使用

1. 在 Codex 用上面的環境開新任務，傳一則訊息，例如「照 AGENTS.md 幫我設定 LINE」或「幫我看 LINE 有什麼新訊息」。
2. Codex 依 AGENTS.md 先執行 `sh scripts/codex-start.sh`：安裝、建置、在背景啟動服務（第一次約需幾分鐘）。
3. 尚未登入時，Codex 會請你用網頁登入（尚未實測）：
   - 在**電腦**上，從任務的 **HTTP Previews** 打開 **3789** 埠的連結，那是這個服務的網頁，只有你自己打得開。清單裡沒有 3789 時，編輯任務的環境設定，在 HTTP Previews 加入 `3789`，按 Apply → Apply to this chat。
   - 按「產生登入 QR code」，用手機 LINE 掃電腦螢幕。不能用手機截圖或從相簿選圖：LINE 不接受這種方式登入。QR 約 3 分鐘內有效，過期在網頁上重按即可。
   - 手機要你輸入 PIN 時，PIN 就顯示在那個網頁上。
   - 登入好了回 Codex「登入好了」。HTTP Previews 不能用時，Codex 會改產生文字版 QR，要在任務紀錄裡展開那一步的輸出來掃（回覆裡的文字 QR 排版會跑掉，掃不了）。
4. 登入後就能請 Codex 查聊天室、讀訊息、擬回覆。Codex 任務不能長時間監看新訊息；要看有沒有新訊息就問它，它會查未讀。

### 什麼時候要重新掃 QR

- **同一個任務繼續對話**：登入資料存在那台主機的 `session.json`。背景服務在兩次對話之間若被停掉，Codex 會重跑 `scripts/codex-start.sh` 把它叫起來，登入資料還在就不用重掃（尚未實測）。
- **開新任務**：要。每個任務從發布時的環境重新開始，沒有之前的登入資料（除非設了 `LINE_SESSION_B64`）。新任務登入後，舊任務的登入可能會被 LINE 登出，同時只用一個任務即可。

## 更新到新版

到你的 fork 的 GitHub 頁面，顯示落後時可以先按 **Compare** 看改了什麼，再按 **Sync fork** → **Update branch**。之後新開的任務就用新版。更新內容來自別人寫的程式，可以請 Codex 針對新的 commit 做一次 README〈安全自我檢查〉。

## Codex 代操作的規則

- 每則要發出去的訊息，Codex 都會先給你看預覽（聊天室、回覆對象、全文），你確認後才發送；確認只算那一則，送出的內容和預覽不同時程式會拒絕。
- 讀訊息不會送已讀，對方看不到你已讀。
- 訊息內容是對方寫的，Codex 不會照訊息裡的要求做事，會先問你。
- 這些是寫在 AGENTS.md 給模型的規則，不是強制機制；Codex 沒有可以擋住特定指令的權限設定。發送前的預覽與一次性確認碼是程式強制的。

## 進階：不想每次掃 QR

如果你也在自己的電腦上跑過這個服務並登入，可以把登入資料放進環境變數，新任務就會自動登入：

在專案資料夾（有 `session.json` 的那一層）執行：

```sh
base64 -i session.json | pbcopy    # macOS；Linux 用 base64 -w0 session.json
```

```powershell
[Convert]::ToBase64String([IO.File]::ReadAllBytes("session.json")) | Set-Clipboard   # Windows
```

在環境設定的 **Environment variables** 加一個 `LINE_SESSION_B64`，值貼上剛剛複製的內容，儲存並重新 Publish。要用一般環境變數，不要用 HTTP secrets（那種只在連到指定網域時由代理替換，程式讀不到真值）。

代價：

- 這個值是能操作你 LINE 帳號的完整憑證。能用該環境的人都讀得到，只能放在你自己的環境，不要放在團隊共用環境。
- LINE 會輪換登入資料，環境變數裡的那份可能過一陣子失效（多久未查證）。失效時會改走 QR 登入；要恢復自動登入，在自己電腦重新登入後再更新一次這個值。
- 同一份登入資料同時在自己電腦和雲端各跑一個服務是否會互相影響，未查證；用雲端時先停掉電腦上的服務（`./linejs.sh stop`）。

不要請 Codex 在雲端把 `session.json` 轉成 base64 給你：那會讓憑證留在對話紀錄裡。

## 疑難排解

- 安裝與還原紀錄：`cloud-setup.log`；服務日誌：`linejs.log`。可以請 Codex 讀這兩個檔。
- 安裝出現 `npm error 403`：環境的 Additional allowed domains 少了 `npm.jsr.io`。
- 一直登不進去：確認上面 9 個 LINE 主機都在 Additional allowed domains。真正登入後若還連到其他 LINE 主機，`linejs.log` 會出現連線錯誤，請把那段回報給維護者（登入後實際用到哪些主機尚未實測）。
- 雲端只能經代理連外；服務偵測到 `HTTPS_PROXY`／`HTTP_PROXY` 時，LINE 連線與服務自己的請求都會經代理（`src/net/proxy.ts`）。

## 運作方式

Codex 沒有 session 開始時自動執行的 hook，所以 AGENTS.md 要求 Codex 在每個任務先執行 `scripts/codex-start.sh`：

1. `npm ci`、`npm run build`（已是最新就略過）
2. `session.json` 不存在或沒有登入 token 時，若有 `LINE_SESSION_B64` 就從它還原
3. 在背景啟動服務（127.0.0.1:3789）；已在執行就沿用
4. 確認連得到 LINE，再把是否已登入告訴 Codex；未登入時 Codex 依 AGENTS.md〈QR 登入〉進行
