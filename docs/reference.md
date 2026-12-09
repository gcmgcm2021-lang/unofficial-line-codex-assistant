**繁體中文** ｜ [English](reference.en.md) ｜ [日本語](reference.ja.md)

# 技術參考

使用說明見 [README](../README.md)。本文件說明網頁行為、設定、通訊協定、機器人 API、CLI 與管理腳本。

## 系統架構

```mermaid
flowchart LR
    LINE[LINE 服務] <--> Provider[LineProvider adapter\n@evex/linejs 3.5.0]
    Provider <--> Backend[Node TypeScript 後端\nsession 與記憶體快取]
    Backend <-->|WebSocket 訊息與頻道| Browser[Vite / vanilla TypeScript 網頁]
    Backend <-->|同埠 HTTP 靜態頁與媒體| Browser
```

後端預設只綁定 `127.0.0.1`（可在 `config.yaml` 改，見〈設定〉），預設埠 `3789`。後端 `tsc` 建置至 `dist/`；前端 Vite 建置至 `dist/web/`。訊息只存記憶體（每頻道最多 500 則，同 id 去重，編輯覆寫），不使用資料庫；貼圖、大頭照與收到的媒體經後端以 LRU（預設 200MB）快取後由同埠 HTTP 提供。

OpenChat adapter 另有 10 分鐘的記憶體歷史快取，最多 5 個聊天室、各 5000 則；同聊天室的併發查詢共用一次歷史遍歷，以訊息時間與 id 為分頁錨點，並合併即時訊息、收回與回應。過期重新取得時重讀回應狀態；媒體只在訊息所在頁面已提供後才授權下載。登出或切換帳號會作廢尚未完成的查詢，避免舊帳號結果流入新帳號。

## 環境需求

- Node.js **≥ 22** 與 npm。
- 可連線至 JSR、npm 與 LINE 的網路。
- 能掃描 QR 並確認 PIN 的 LINE 次要帳號。
- `@evex/linejs` 與 `@evex/linejs-types` 均固定 **3.5.0**（JSR）；其餘直接依賴也須釘選版本。

先前上游 3.4.2 的 Thrift 依賴包含 high 漏洞，本專案以 `overrides` 釘選修補版 `thrift@0.23.0`；升級至 3.5.0 後仍保留此 override。修補依據：[CVE-2026-41636](https://github.com/advisories/GHSA-r67j-r569-jrwp)。

## 網頁

開啟 `http://127.0.0.1:3789`。有可復用的 `session.json` 時直接進入聊天視窗；否則點「產生登入 QR code」，用次要帳號掃描並確認畫面 PIN。QR URL 與 PIN 只經 WebSocket 送給按下按鈕的那個連線一次，不入日誌或檔案；重新整理不會重播。失敗不自動循環，須再按按鈕。左側分「聊天」與「好友」兩個分頁（含大頭照與未讀數）；「聊天」分頁依最近活動排序，每列顯示最後一則訊息（群組與社群前面加寄件者名稱）與時間（今天顯示時刻、昨天顯示「昨天」，更早顯示日期），載入時取自 LINE 的聊天摘要，之後隨即時訊息、編輯與收回更新；右側為訊息：連續同一人的訊息合併顯示頭像與名稱（名稱完整不斷行；社群管理員旁有皇冠、共同管理員旁有盾牌徽章）、時間（24 小時制）顯示在訊息後方、每天的訊息上方有日期分隔（今天／昨天／月日，跨年加年份）、往上捲動載入更早的歷史、捲離最新訊息時右下角出現「↓ 最新訊息」按鈕（期間收到他人的訊息會改為「↓ N 則新訊息」，點一下回到最底）、自己發的訊息在時間上方顯示「已讀」（1 對 1）或「已讀 N」（群組與聊天室；社群沒有已讀回執）、開啟有未讀的聊天會標出未讀分隔線。可傳送文字（Enter 送出、Shift+Enter 換行）、圖片（按「媒體」可一次選多個，或直接在輸入框**貼上／拖入**多張圖片／影片；先出現預覽，按「送出」後依序逐檔上傳，顯示「第 n/N 個」與上傳百分比，最後若有草稿文字則一併在全部檔案之後送出；僅 PNG／JPEG／GIF 圖片與 MP4／MOV 影片）與貼圖（「貼圖」面板列出此帳號已擁有的貼圖包，點一下即送出；也可用 ID 手動送出）；收到的圖片／GIF 直接顯示（點擊放大）、影片按下播放才載入、語音可直接播放、訊息搜尋（只搜尋已載入的訊息：點標題列「搜尋」或按 Ctrl／⌘＋K 輸入關鍵字，符合的訊息以底色標示，點結果會跳到該訊息並開啟所屬聊天室）。位置、聯絡人、檔案與卡片訊息以小卡顯示 LINE 附帶的文字資訊（位置的名稱、地址與「在地圖上開啟」連結；聯絡人名稱；檔名、大小與「下載」連結；卡片訊息的替代文字）。檔案一律以附件下載（`Content-Disposition: attachment`、`application/octet-stream`，瀏覽器不會在此頁開啟或執行內容），只限本服務收過的檔案訊息，收回後不再提供，E2EE 社群檔案無法下載；通話等其他類型只顯示類型佔位。**已讀回報**：聊天視窗開著且頁面可見時，會對 LINE 回報已讀到最新訊息（對方會看到「已讀」），可用 `chat.sendReadReceipts: false` 關閉。右上「登出」會先跳出確認框，確認後撤銷 LINE 端登入並清除 `session.json` 與快取。

**其他網頁行為**：
- **連結**：訊息文字中的 `http://`、`https://` 網址會變成可點的連結，在新分頁開啟（帶 `rel="noopener noreferrer"`，對方網站拿不到本頁，也不會收到 Referer）；句尾標點與多餘的右括號不算進網址，其他協定（如 `ftp://`）不轉連結。伺服器不會去抓取任何網址，也沒有連結預覽卡片（刻意不做：瀏覽器端受 CSP 與 CORS 限制讀不到，伺服器代抓則有 SSRF 與洩露 IP 的風險）。
- **LINE 表情貼**：收到的訊息若含 LINE 表情貼，會在文字中以小圖顯示；整則只有表情貼時放大顯示。圖片由伺服器向 LINE 公開 CDN 代取（瀏覽器不直接連 LINE），只顯示靜態圖；取不到時保留原本的替代文字。網頁目前不能送出 LINE 表情貼（一般 emoji 照常可輸入）。
- **成員人數**：群組、多人聊天室與社群在對話標題列（以及沒有最新訊息時的聊天列表）顯示目前人數，例如「社群 · 345 人」。人數取自載入聊天列表時 LINE 回傳的資料（社群為該聊天室的成員數，取不到時不顯示）；群組成員變動會觸發清單重新整理而更新，社群人數則在下次重新整理聊天列表時更新。
- **系統訊息**：LINE 的成員異動事件（`CHATEVENT`，目前支援 `C_MI`）顯示為置中的灰色小膠囊，例如「XX 新增 OO 至群組」；其他未確認含義的事件類型一律顯示「［系統訊息］」佔位，不猜測內容。
- **記事本**：群組與社群的記事本發文通知（LINE 的 `POSTNOTIFICATION`；群組為 `serviceType: GB`、社群為 `SN`）以「記事本」小卡顯示 LINE 在通知裡附帶的摘要，沒有摘要時顯示「新貼文」；網頁不另外抓取全文。相簿與分享的 LINE VOOM 貼文同屬此類型，仍只顯示「［訊息］」佔位。通知格式取自其他用戶端的實測紀錄，尚未以真實帳號確認。
- **收回**：對方（或你在其他裝置上）收回訊息時，該訊息改為「XX 已收回訊息」（自己的顯示「你已收回訊息」），引用它的回覆顯示「［已收回的訊息］」，圖片／影片／語音／檔案也不再提供下載；收回通知比訊息本身先到時同樣只顯示佔位。只處理本服務已收過的訊息 id，不依通知內容猜測是哪一則。自己的訊息可在右鍵選單按「收回」（會先確認；LINE 只允許收回一段時間內送出的訊息，被拒時顯示一般錯誤）；社群裡要先從此頁送過訊息，服務才認得你在該社群的成員 id。
- **回應（reaction）**：訊息下方顯示 LINE 六種預設回應（👍 讚、❤️ 愛心、😆 好笑、😲 驚訝、😢 難過、😱 天啊）的人數，你按過的會標亮；右鍵選單「回應…」或點小膠囊即可送出，點自己已選的回應則取消（對方會看到，與送出訊息共用頻率上限）。一般聊天室的回應隨訊息與歷史載入，LINE 的即時回應通知格式尚未驗證，因此他人的新回應要重新載入歷史才會出現；社群另有即時狀態事件（`NOTIFIED_UPDATE_MESSAGE_STATUS`）會即時更新。LINE 新版的自訂回應不顯示。
- **@ 提及**：在群組、聊天室或社群的輸入框打 `@` 會列出在此聊天室發過言的人（最近發言者在前），繼續打字可篩選，↑／↓ 選擇、Enter 或 Tab 確認、Esc 關閉（輸入法選字中的 Enter 不會選取）；也可點訊息上的人名或用右鍵選單「@ 提及」。只有從清單或人名加入、且 `@名字` 仍完整留在文字中的才會成為真正的標記，自己手打的 `@名字` 只是文字。端對端加密聊天室的標記資料會一併放進加密內容，不只留在明文（尚未以真實帳號確認 LINE App 的顯示）。收到的訊息裡被 @ 的人名以強調色顯示，@ 你或 @All 另加黃色底色；範圍以 LINE 附帶的提及資料為準，資料不合（超出文字、重疊）的部分不標示。社群裡你的成員 id 與帳號不同，因此社群中 @ 你的訊息只有一般強調色。
- **踢出成員**：在群組（LINE 讓任何成員踢人）或你是管理員／共同管理員的社群裡，對別人的訊息按右鍵（觸控長按）會出現「踢出」，社群另有「踢出並封鎖」（對方無法再加入）；都會先確認，LINE 拒絕時顯示一般錯誤。開啟群組／社群時網頁會查一次你在那裡的身分（保留 5 分鐘），查不到就不顯示這些項目；伺服器不自行判斷權限，以 LINE 為準。「踢出並封鎖」對應 LINE 協定的 `BANNED` 狀態，尚未以真實帳號確認。
- **刪除他人訊息**：在你是管理員／共同管理員的社群裡，對別人的訊息按右鍵（觸控長按）會出現「刪除訊息」，確認後所有人都看不到該訊息內容（網頁顯示為已收回）；LINE 拒絕時顯示一般錯誤。一般群組沒有這個功能（LINE 未提供）。尚未以真實帳號確認。
- **桌面通知**：右上「通知」按一下會向瀏覽器要求通知權限並開啟（按鈕轉為強調色；設定存在瀏覽器的 localStorage，再按一次關閉）。只在頁面不在前景時通知他人傳來的新訊息；每個聊天室最多一則通知，新訊息會取代舊的；點通知回到頁面並開啟該聊天室，讀過後通知自動收起。通知內容（寄件者與訊息摘要）會出現在作業系統的通知中心。需要安全環境（`127.0.0.1`／`localhost` 或 HTTPS），其他 http 位址不顯示此按鈕。
- **草稿**：切換聊天室時，未送出的文字（含 @ 提及與回覆對象）保留在原聊天室，回來時還原；只存頁面記憶體，重新整理或登出即清除。已選取的圖片／影片不保留。
- **端對端加密群組的金鑰**：本服務不自行建立群組金鑰，只使用 LINE 發下的金鑰。群組成員剛變動、LINE 還沒發下新金鑰時，此時傳送會失敗（草稿保留），收到的訊息（含即時訊息）顯示「無法解密」；成員用官方 App 發言、LINE 建立新金鑰後即恢復。這是為了避免本服務建立的金鑰與官方 App 的金鑰並存，導致整個群組之後都無法解密（[#2](https://github.com/JS-PACKAGE/LINE.js/issues/2)）。
- **訊息搜尋與保留**：只搜尋目前保留的訊息，依時間由新到舊排列；完整計數與結果不截斷，但僅建立可見範圍及前後緩衝列的 DOM。支援方向鍵、Home／End 與 Enter／空白鍵跳轉。前端每聊天室最多 500 則、全部最多 10,000 則，超過總量時淘汰非目前聊天室的較久未使用快取；畫面明示上限、目前筆數與移出筆數。歷史以連續窗口向上移動，仍可繼續載入更舊訊息；按「最新訊息」或離開歷史窗口後重進聊天室會重新取得最新頁。引用跳轉與提及候選僅涵蓋保留範圍。搜尋不額外載入歷史或回報已讀；一般聊天只在最新窗口、頁面可見且置底看到最新訊息時回報已讀。
- **歷史重試與回應更新**：初次載入歷史失敗時可按重試；回應更新只替換回應膠囊，不重建圖片、影片或語音。
- **登出清理**：清除搜尋、聊天內容、個人資料、圖片檢視器、對話框與該帳號的桌面通知，保留通知偏好設定。
- **斷線覆蓋與心跳**：與本機服務的 WebSocket 中斷時，整個畫面會被「與伺服器斷線」覆蓋；恢復後自動移除並重新同步訊息（完整 snapshot 按聊天室分批傳送，頁面合併重繪）。網頁每 30 秒送一次 `ping`，10 秒內沒收到 `pong` 就放棄這條連線並重連；頁面回到前景時立即探測一次，並跳過重連的退避等待（背景分頁的計時器會被瀏覽器節流）。伺服器另以 WebSocket 協定層 Ping 每 30 秒檢查，連續兩輪未回應的連線直接關閉。斷線原因會記錄：瀏覽器主控台印出 `LINE Assistant 連線中斷`（時間、close code／reason 或「no pong」、已連線秒數、前景／背景、是否在線），服務日誌印出 `WS_CLOSED page|bot code=… after=…s`（心跳逾時為 `heartbeat-timeout`），不含標頭、cookie 或 Token。
- **鍵盤**：聊天清單中以 ↑／↓ 移動、Home／End 跳到頭尾、Enter 或空白鍵開啟；在清單上方的搜尋框按 ↓ 進入清單，清單第一列按 ↑ 回到搜尋框。Ctrl／⌘＋K 開啟訊息搜尋（瀏覽器自己的 Ctrl／⌘＋F 不受影響）。
- **手機版**：視窗寬度 ≤ 720px 時，聊天與好友清單收進左側抽屜，由對話標題列左上角的「☰」漢堡按鈕開啟（點背景或按 Esc 關閉，選取聊天室後自動關閉）；尚未選聊天室時預設展開。桌機版面不變。

可安裝為 PWA（瀏覽器「安裝」；含 favicon 與 manifest）。Service worker 只快取公開靜態檔，不碰 `/media/*` 與 `/ws`；頁面一律網路優先。網頁會鎖定瀏覽器原生右鍵選單（輸入欄位除外），右鍵改為訊息選單（可收回自己的訊息；觸控長按亦同。聊天頻道上右鍵可顯示並複製頻道 ID，左上角自己的名稱上右鍵可顯示並複製自己的 ID），此為操作便利而非安全機制。聊天列表未讀數取自 LINE 端計數，開啟並回報已讀後清除；在手機等其他裝置讀過（LINE 的 `SEND_CHAT_CHECKED`）也會即時清除。群組改名、換圖、成員加入或離開、好友換名字或大頭照時，服務會重新向 LINE 取得頻道清單（同一波變動只取一次，且最多每 30 秒一次）。

在聊天室訊息上按右鍵（觸控長按），選「顯示寄件者 ID」可查看與複製其他人的 ID。機器人 API 從即時 `message`／`message:edit` 的 `message.senderId`，或 `history` 的 `messages[].senderId` 取得；仍限 `api.chats` 內的聊天室。社群回傳的是社群成員 ID，不是一般 LINE 帳號 ID；此功能不查詢未出現過的成員。

`session.json` 包含憑證與 E2EE key material，必須以權限 `600` 保存，不得分享或提交。`config.yaml` 為個人設定，不入版本控制；設定機器人 Token 後它含有明文 Token（`api.token`），等同憑證，服務會把權限改為 `600`，不得分享或提交。舊版的 `api-token.json` 已停用，啟動時自動刪除。`linejs.pid`（執行中服務的 PID，供 `stop`／`restart` 使用）同樣不入版本控制。

`src/line/session.ts` 的 SessionStorage 沿用 linejs FileStorage 契約，改以序列化、權限 `600` 的暫存檔與原子替換保存資料，避免併發寫入遺失 token／key。既有檔案會收緊權限；損壞 JSON 或 symlink 拒絕載入，不覆寫原資料。寫入失敗會使後續 `flush()` 失敗，不冒充 session 已保存。

## 設定

`config.example.yaml` 已附逐項繁體中文說明。首次啟動若缺少 `config.yaml`，會以不覆寫既有檔案的方式自動建立；有個人設定時優先使用個人設定。欄位分為 `server`、`line`、`history`、`cache`、`chat`、`api`、`limits`（`chat`、`api` 區段與 `limits.downloadMaxBytes`、`limits.uploadVideoMaxBytes`、`limits.uploadFileMaxBytes` 可省略，舊設定檔照常運作；`api` 預設關閉）。已移除的 `jev` 區段若仍留在舊 `config.yaml` 中會被忽略，不會報錯。

- 監聽 host：預設且建議 `127.0.0.1`。以 `config.yaml` 為準，可改為其他主機名稱、IPv4 或 IPv6；程式不再強制本機迴路。網頁沒有帳號密碼，能連到該位址的人就能操作已登入的 LINE 帳號，啟動時非本機位址會印出警告。**不限制 `Host` 標頭**：不論監聽哪個位址，用任何 IP 或網域名稱連入都可以（例如反向代理、區網名稱、通道服務）；`Origin`、cookie 與 Token 檢查不變，`Sec-Fetch-Site: cross-site` 的請求仍拒絕。代價是不再防 DNS rebinding（攻擊者網域解析到本機位址時，該網頁與自己同源）。
- port：預設 `3789`，可調整；host 與 port 從 `config.yaml` 讀取，程式不得寫死。
- LINE 裝置：預設 `ANDROIDSECONDARY`。
- 歷史筆數：預設 50，單次最多 100。
- 每頻道訊息快取：最多 500 則；媒體 LRU：預設 200MB。
- 用戶端送入的 WS frame：最多 256KB；文字：最多 8000 字。
- 發送：每 WS 連線最多每秒 5 次；媒體上傳：圖片每檔最多 10MB（PNG／JPEG／GIF）、影片每檔最多 50MB（MP4／MOV，`limits.uploadVideoMaxBytes` 可調，上限 200MB；影片整份暫存於記憶體）；機器人另可上傳 M4A／MP3 聲音檔、PDF、文字檔，每檔最多 50MB（`limits.uploadFileMaxBytes`，上限 200MB）。每分鐘最多 5 次，網頁與所有機器人各自一份額度。
- 收到的媒體與檔案：每個最多 50MB（`limits.downloadMaxBytes`），超過者只顯示類型標籤（檔案的下載會失敗）。
- 媒體下載排程：全域實際並行最多 4 個、FIFO 等待最多 64 個，相同 ID 共用請求；佇列滿時回既有 HTTP 404，可稍後重試。收回／登出取消等待並拒絕舊結果；已啟動工作保留槽位至上游結束，不冒充已取消下載。
- 機器人 API：預設關閉；`api.enabled`、`api.chats`（必填、至少一個聊天室 id）、`api.sendsPerMinute`（預設 20、≤120）。細節見[機器人 API](#機器人-apiapiws)。

## 通訊協定

同埠 `ws://<host>:<port>/ws`（預設 `ws://127.0.0.1:3789/ws`；經 TLS 反向代理或自訂網域時網頁自動改用 `wss://`），JSON frames，用戶端送入的單 frame 上限由 `limits.frameMaxBytes`（≤256KB）決定。升級須同時符合：路徑 `/ws`、`Origin`（`http` 或 `https`）的主機與 `Host` 相同、並帶有首頁下發的 HttpOnly／SameSite=Strict 瀏覽器 cookie；否則回 403。反向代理須轉發 WebSocket 升級標頭並保留原始 `Host`（nginx：`proxy_set_header Host $host;`、`proxy_set_header Upgrade $http_upgrade;`、`proxy_set_header Connection "upgrade";`）。完整型別見 [`src/ws/protocol.ts`](../src/ws/protocol.ts)。

已提供：

| 方向 | type | 用途 |
|---|---|---|
| Server → Client | `hello` | 協定版本 2 與伺服器版本；收到後前端清空本機快取，等待完整 snapshot |
| Server → Client | `auth:state` | `restoring`／`idle`／`authenticating`／`ready`／`error` |
| Server → Client | `auth:qr` / `auth:pin` | 一次性，只送給發起 `auth:start` 的連線 |
| Server → Client | `auth:ready` | 登入完成與帳號資料；連線即送 snapshot（`channels`，以及按聊天室分批的 `messages` 影格） |
| Server → Client | `channels` | 頻道 snapshot；新增頻道或刷新後重送。頻道帶 `lastMessage`（最後一則訊息，作為清單預覽）與 `lastMessageAt` |
| Server → Client | `channel` | `{ channel }`：單一頻道變動（新訊息、編輯、收回使預覽改變，或已讀清除未讀數）；只給網頁 |
| Server → Client | `chat:checked` | `{ chatId }`：此帳號在其他裝置（手機）讀過該聊天室，網頁清除其未讀數；只給網頁 |
| Server → Client | `messages` | 連線時的訊息 snapshot：`{ chatId, messages }`，同聊天室可有多個影格，依 ID 合併（舊訊息，不計未讀） |
| Server → Client | `message` / `message:edit` | 即時訊息與覆寫既有訊息 |
| Server → Client | `message:unsend` | `{ chatId, messageId }`：該訊息已被收回，改顯示佔位（`Message.unsent: true`，不含內容） |
| Server → Client | `message:reactions` | `{ chatId, messageId, reactions? }`：該訊息的回應改變（`{ counts, mine? }`；省略表示沒有人回應）。只給網頁 |
| Server → Client | `status` / `error` | LINE 監聽狀態與 generic 錯誤 |
| Server → Client | `history` / `sent` | 歷史一頁（含 `cursor`）／發送確認 |
| Server → Client | `read` | 他人已讀位置（開啟聊天的快照與即時增量） |
| Client → Server | `auth:start` / `auth:logout` | 開始 QR 登入／登出 |
| Client → Server | `history:fetch` / `message:send` | 載入歷史一頁／發送文字、圖片（先 `POST /media/upload`）或貼圖 |
| Client → Server | `stickers:list` → `stickers` | 取得此帳號已擁有的貼圖包與貼圖 id |
| Client → Server | `profile:get` → `profile` | `{ requestId }`：取得自己的 `profile`（`userId`、`displayName`、`pictureId?`，同 `auth:ready`）；只讀伺服器登入時取得的資料，不呼叫 LINE；未登入回 `INVALID_REQUEST` |
| Client → Server | `chat:admin-token:get` → `chat:admin-token` | `{ requestId, chatId }`：取得該聊天室的一次性管理員權杖；只回要求者 `{ requestId, chatId, token, createdAt }` |
| Server → Client | `chat:admin-token:changed` | `{ chatId }`：僅通知網頁權杖已失效，不含明文；已開啟的權杖視窗重新取得 |
| Client → Server | `message:unsend` | `{ requestId, chatId, messageId }`：收回自己的訊息（僅網頁；伺服器只接受本帳號的訊息，與 `message:send` 共用頻率上限）；成功時廣播 `message:unsend` |
| Client → Server | `message:react` | `{ requestId, chatId, messageId, reaction }`：`NICE`／`LOVE`／`FUN`／`AMAZING`／`SAD`／`OMG`，`null` 取消（僅網頁；只接受伺服器已顯示、未收回的訊息，與 `message:send` 共用頻率上限）；成功時廣播 `message:reactions` |
| Client → Server | `chat:read` | 回報已讀到某則訊息（無回應；僅限伺服器已顯示過的訊息，每個位置只送一次） |
| Client → Server | `message:send`（`mentions`／`replyTo`） | 發送文字時可附 @ 提及與回覆目標（右鍵訊息選單：回覆、@ 提及、複製文字；圖片另有複製圖片、下載圖片，影片可下載影片） |
| Client → Server | `chat:membership:get` / `chat:member:remove` | 查詢自己在群組／社群的身分（回 `chat:membership { requestId, chatId, memberId, role? }`）／踢出成員（`{ requestId, chatId, memberId, block? }`，`block` 僅社群；成功回 `chat:member:removed`，與 `message:send` 共用頻率上限） |
| Client → Server | `chat:message:delete` | 社群管理員刪除他人訊息（`{ requestId, chatId, messageId }`，只限伺服器已顯示、未收回、非自己所發的訊息；成功回 `chat:message:deleted` 並廣播 `message:unsend`，與 `message:send` 共用頻率上限） |
| Client → Server | `channels:refresh` / `ping` → `pong` | 重新載入頻道／連線保活（伺服器回 `pong`，網頁以此判斷連線仍通） |
| Server → Client | `api:state` / `api:token` | 機器人 API 狀態（只給網頁）／剛產生的 Token（只送給要求的那個連線，僅此一次） |
| Client → Server | `api:token:create` / `api:token:revoke` | 產生或撤銷機器人 Token（僅網頁連線可用，機器人不行） |

HTTP：`GET /media/:mediaId`（貼圖、貼圖包圖示、大頭照與原圖、收到的圖片／影片／語音；支援 Range）與 `POST /media/upload`（圖片／影片上傳）皆需瀏覽器 cookie 與同源；機器人另以 Bearer Token 使用 `POST /api/media/upload`（見下）。WS 不傳媒體位元組。

### 機器人 API（`/api/ws`）

讓你自己的程式（機器人）收發訊息。**預設關閉**，啟用需要三步：

1. 在 `config.yaml` 加入並**重啟服務**（範本見 `config.example.yaml`）：
   ```yaml
   api:
     enabled: true
     chats:                      # 機器人可存取的聊天室 id，至少一個；未列出的聊天室對機器人視為不存在
       - c0123456789abcdef0123456789abcdef
     sendsPerMinute: 20          # 所有機器人合計每分鐘最多發送幾則（1～120，可省略，預設 20）
   ```
   `enabled: true` 卻沒有有效的 `chats` 時，服務啟動會直接失敗（避免「空清單＝全部」的誤會）。
2. 產生 API **連線用 Bearer Token**：`npm run cli -- token`（見 [CLI `token`](#token重新產生或撤銷機器人-api-token)）。Token 以明文寫入 `config.yaml` 的 `api.token`（權限 600，不入版控），之後可在該檔查看；也可以自己填寫（16～512 個可見 ASCII 字元，改完需重啟服務）。這種連線 Token 只能用 CLI 管理，與下述聊天室管理員權杖不同。
3. 機器人連到 `ws://<host>:<port>/api/ws`（預設 `ws://127.0.0.1:3789/api/ws`），帶標頭 `Authorization: Bearer <Token>`。

**連線規則**
- 升級須同時符合：`api.enabled`、**不可帶 `Origin`**（瀏覽器的 WebSocket 一定會帶，所以任何網頁都無法使用這個入口，即使 Token 外洩到網頁也一樣）、Token 正確（以固定時間比對）。失敗一律回 403，不透露是哪一項；同時最多 4 個連線，超過回 429。
- 換 Token 或撤銷會**立即**中斷所有機器人連線（close code 1008），舊 Token 不再有效。

**可以做什麼（影格白名單）**

| 方向 | type | 說明 |
|---|---|---|
| 機器人 → 服務 | `message:send` | `{ requestId, chatId, text, mentions?, replyTo? }` 或 `{ requestId, chatId, mediaId }`（`mediaId` 須來自機器人自己的 `POST /api/media/upload`，送出一次即失效）；`sticker` 回 `INVALID_REQUEST`，網頁的上傳 ID 回 `UPLOAD_EXPIRED`。成功回 `sent { requestId, messageId }` |
| 機器人 → 服務 | `history:fetch` | `{ requestId, chatId, limit?, before? }`：與網頁相同的分頁，但不附已讀快照 |
| 機器人 → 服務 | `profile:get` | `{ requestId }`：隨時取得自己的 ID 與名稱，回 `profile { requestId, profile: { userId, displayName, pictureId? } }`（同 `auth:ready`；不呼叫 LINE，與 `history:fetch` 共用每連線每秒 10 次；未登入回 `INVALID_REQUEST`） |
| 機器人 → 服務 | `chat:admins:get` | `{ requestId, chatId }`：取得指定社群聊天室的全部現任管理員與共同管理員（含未發言者）；只限 `api.chats`，與 `history:fetch`／`profile:get` 共用每連線每秒 10 次。只回要求者 `chat:admins { requestId, chatId, ownMemberId, admins: [{ userId, displayName, role, pictureId? }] }`；`role` 為 `admin`／`coAdmin`，`displayName` 是字串，`ownMemberId`（自己在該聊天室的成員 ID）與 `userId` 均符合 `/^p[A-Za-z0-9]{10,64}$/`。普通群組／私聊不支援（`CHAT_ADMINS_UNSUPPORTED`）；未登入或未知／未授權聊天室回 `UNKNOWN_CHAT`；LINE 查詢失敗、ID 不合法或分頁不完整回 `CHAT_ADMINS_FAILED`，不回部分名單。網頁 `/ws` 不提供此操作 |
| 機器人 → 服務 | `chat:admin-token:get` | `{ requestId, chatId }`：取得 `api.chats` 內已知聊天室的明文權杖，回 `chat:admin-token { requestId, chatId, token, createdAt }` |
| 機器人 → 服務 | `chat:admin-token:consume` | `{ requestId, chatId, token }`：成功即銷毀並替換權杖，回 `chat:admin-token:consumed { requestId, chatId }`（不含新值）；新權杖隨即以推送影格告知所有已連入外掛 |
| 機器人 → 服務 | `chat:membership:get` | `{ requestId, chatId }`：本帳號在 `api.chats` 內群組／社群的身分，回 `chat:membership { requestId, chatId, memberId, role? }`（群組：`memberId` 為自己的 mid、無 `role`；社群：`memberId` 為自己的社群成員 ID，`role` 為 `admin`／`coAdmin`，一般成員省略）。私聊／多人聊天室回 `MEMBERSHIP_UNSUPPORTED`，失敗回 `MEMBERSHIP_FAILED`；與 `history:fetch` 共用每連線每秒 10 次 |
| 機器人 → 服務 | `chat:member:remove` | `{ requestId, chatId, memberId, block? }`：踢出 `api.chats` 內群組／社群的成員。群組的 `memberId` 為 `u` 開頭 mid、不支援 `block`（`MEMBER_REMOVE_UNSUPPORTED`）；社群的 `memberId` 為 `p` 開頭成員 ID（即訊息的 `senderId`），`block: true` 為踢出並封鎖，且對象必須屬於該聊天室所屬社群。伺服器不判斷權限，LINE 拒絕時回 `MEMBER_REMOVE_FAILED`；不接受自己；成功回 `chat:member:removed { requestId, chatId, memberId, block }`。與 `message:send` 共用每連線每秒 5 次 |
| 機器人 → 服務 | `chat:message:delete` | `{ requestId, chatId, messageId }`：刪除 `api.chats` 內社群裡別人的訊息（本帳號須為管理員／共同管理員，由 LINE 判斷）。訊息須為服務已顯示、未收回、非聊天事件且非本帳號所發；非社群回 `MESSAGE_DELETE_UNSUPPORTED`，LINE 拒絕回 `MESSAGE_DELETE_FAILED`；成功回 `chat:message:deleted { requestId, chatId, messageId }`，另收到該訊息的 `message:unsend`。與 `message:send` 共用每連線每秒 5 次 |
| 機器人 → 服務 | `ping` → `pong` | 保活；服務另以 WebSocket 協定層 Ping 每 30 秒檢查，連續兩輪未回應即斷線（一般 WebSocket 函式庫會自動回應） |
| 服務 → 機器人 | `hello`、`auth:state`、`status` | 連線即送；`hello` 保留數字 `protocol: 2` 與 `serverVersion`，以 `capabilities: ["chat:admins", "chat:admin-token", "chat:members", "chat:member-joined", "chat:member-updated", "chat:message-delete", "chat:note-posted", "media:upload"]` 宣告擴充。`auth:state` 不是 `ready`（LINE 尚未登入）時還不能收發 |
| 服務 → 機器人 | `auth:ready` | 含自己的 `profile.userId`，可排除一般聊天室中自己發的訊息；OpenChat 須改用 `chat:admins` 回應的 `ownMemberId` |
| 服務 → 機器人 | `channels` | 只含 `api.chats` 內的聊天室；有變動時重送 |
| 服務 → 機器人 | `chat:admin-token` | **主動推送**（無 `requestId`）`{ chatId, token, createdAt }`：連線時、登入完成、頻道清單更新與每次成功兌換後，推送 `api.chats` 內已知聊天室的目前權杖給所有已連入外掛 |
| 服務 → 機器人 | `chat:admin-token:changed` | `{ chatId }`：`api.chats` 內聊天室從伺服器清單移除、權杖作廢時通知；不含明文。登出時以 `auth:state` 非 `ready` 表示全部作廢 |
| 服務 → 機器人 | `chat:member-joined` | `{ chatId, member: { userId, displayName, pictureId?, pictureUrl? } }`：有人加入 `api.chats` 內的社群聊天室時，推送給所有已連入的機器人（LINE 只在各社群聊天室自己的事件串回報加入，因此服務會讀取 `api.chats` 內社群的事件：每個社群聊天室以 linejs 的 `SquareChat.listen()` 讀取（每秒一次；啟動失敗時 2、4、8… 秒後以新的聊天室物件重新開始，最多 60 秒）。會多出對 LINE 的請求，每個社群每秒約一次，社群越多越多；開始時另以 `getMembers()` 分頁讀一次全部成員作為名稱／大頭貼快取，人多的社群請求較多。`listen()` 先讀到最新位置（不發出事件），之前的加入不推送；`userId` 為社群成員 ID，符合 `/^p[A-Za-z0-9]{10,64}$/`；`pictureUrl` 為 LINE 公開 CDN 上的大頭貼連結（`https://obs.line-scdn.net/…`，沒有大頭貼時省略），`pictureId` 則是本服務 `/media/` 路徑用的 ID；包含本帳號自己加入）。不重播、網頁不收；只限社群，一般群組不送。服務日誌記錄 `LINE 社群成員加入：chat=… member=… name="…" picture=https://obs.line-scdn.net/… bots=N`（含暱稱與大頭貼網址；沒有大頭貼時 `picture=-`；結尾為送達的機器人連線數，沒送出時為 `skipped=no-bot-connected`（當下沒有機器人連線，不重播）等原因） |
| 服務 → 機器人 | `chat:member-updated` | `{ chatId, member: { userId, displayName, pictureId?, pictureUrl?, role?, changes } }`：`api.chats` 內社群聊天室的成員改名或換大頭貼時推送（LINE 的 `NOTIFIED_UPDATE_SQUARE_MEMBER_PROFILE`，與加入事件同樣讀取各社群事件串）；依 linejs 的用法，收到事件就與成員快取比對 `displayName` 與 `profileImageObsHash`，有變才推送，`changes` 列出變了的項目；快取沒有的成員第一次只建立基準、不推送；`revision` 不比快取新的事件（LINE 重送的舊事件）與名稱、大頭貼都沒變的事件（角色、狀態等）只記診斷；某聊天室事件讀取失敗時服務日誌記一次 `社群事件讀取失敗：chat=… reason=…`，恢復時記 `社群事件讀取恢復：chat=… failures=N`；`membershipState` 不是現任成員（離開、被踢、封鎖等）的更新不推送，只記診斷 `LINE 社群成員更新：非現任成員，略過 … state=…`。不重播、網頁不收；服務日誌記錄 `LINE 社群成員更新個人檔案：chat=… member=… name="…" picture=… changes=… [role=admin|coAdmin] bots=N`。實際部署已收到此事件，但收到的 8 筆大頭貼都不是新的，可能不是個人檔案變更；換大頭貼的情境仍待確認 |
| 服務 → 機器人 | `chat:note-posted` | `{ chatId, createdAt, postId?, messageId?, senderId?, senderName?, preview?, text }`，取不到全文時以 `error: "NOTE_FETCH_FAILED"` 取代 `text`：`api.chats` 內的群組或社群聊天室出現新的記事本貼文時，推送給所有已連入的機器人（網頁不收、不重播）。兩種來源：**(1) 聊天訊息通知**（LINE 的 `POSTNOTIFICATION`，帶 `messageId`、`postId` 與送出通知的 `senderId`／`senderName`；沒有機器人連線時不抓取）：只讀得到該群組本身或該聊天室所屬社群的貼文，通知指向別處、LINE 拒絕、逾時（15 秒）或超過所有聊天室合計每分鐘 20 篇時回 `NOTE_FETCH_FAILED`；`preview` 是通知裡 LINE 附帶的摘要（可能不完整）。**(2) 社群記事本狀態事件**（實測：社群張貼記事本時 LINE 不送聊天訊息，只在全帳號社群推播送出 `NOTIFIED_UPDATE_SQUARE_NOTE_STATUS`，只含社群 ID、篇數與最新建立時間）：最新建立時間晚於登入時間或上次處理的時間、且 `api.chats` 內有屬於該社群的聊天室時，服務以 linejs `base.timeline.listPost` 讀該社群的記事本列表找出新貼文（每次最多 5 篇，同一篇只報一次），再逐篇取全文，推送給該社群每個在 `api.chats` 內的聊天室；沒有 `messageId`，`senderId`／`senderName` 取自列表的作者資訊（有才給），連列表都讀不到時也送 `NOTE_FETCH_FAILED` 但不含 `postId`；刪除記事本不推送。全文皆經 LINE 記事本 API（linejs `base.timeline.getPost`）取得放進 `text`（只有圖片的貼文為空字串）；第一次抓取時 linejs 會替帳號核發 LINE Timeline 頻道權杖。可用 `postId` 去重。來源 (1) 的訊息也會以 `message` 影格送出，帶 `card: { kind: "note", postId, preview? }`。記事本列表與內文 API 的回應格式尚未以真實帳號確認。排查用服務日誌（不含內文）：`LINE 記事本通知：…`（每則可能是記事本的即時訊息：`contentType`、`serviceType`、`locKey`、`postEndUrl`、metadata 欄位名稱、摘要長度與是否辨識成功）、`記事本通知略過：… reason=…`、`記事本全文已推送：…`、`LINE 社群記事本狀態：…`、`社群記事本略過：… reason=…`、`社群記事本列表：… listed=… new=…`、`社群記事本全文已推送：…`、`NOTE_FETCH_FAILED … reason=…`（含 LINE 回傳的狀態碼與簡短訊息），另有 `LINE 未處理事件：op=…`／`LINE 未處理社群事件：type=…` 只記類型 |
| 服務 → 機器人 | `message`、`message:edit`、`message:unsend` | 只有 `api.chats` 內聊天室的**即時**訊息、編輯與收回；包含你自己發的 |
| 服務 → 機器人 | `sent`、`history`、`profile`、`chat:admins`、`chat:membership`、`chat:member:removed`、`chat:message:deleted`、`error` | 對應請求的回應；錯誤只有 generic 代碼（`UNKNOWN_CHAT`、`INVALID_REQUEST`、`RATE_LIMITED`、`SEND_FAILED`、`CHAT_ADMINS_UNSUPPORTED`、`CHAT_ADMINS_FAILED`、`MEMBER_REMOVE_FAILED`、`MESSAGE_DELETE_FAILED`…） |

**上傳檔案**（`hello.capabilities` 含 `media:upload`）：先以 HTTP `POST /api/media/upload` 上傳，標頭與 `/api/ws` 相同（`Authorization: Bearer <Token>`、**不可帶 `Origin`**），本文是檔案原始位元組，回 `{ mediaId }`，10 分鐘內以 `message:send { mediaId }` 送到 `api.chats` 內的聊天室。檔案類型一律以位元組判斷，`Content-Type` 只用來選大小上限（`image/*`、`video/*`、`audio/*`、`application/pdf`、`text/plain`，其餘 415）：

| 內容 | 送到 LINE 的形式 | 上限 |
|---|---|---|
| PNG／JPEG／GIF | 圖片 | `limits.uploadMaxBytes` |
| MP4／MOV | 影片（長度取自 `moov/mvhd`） | `limits.uploadVideoMaxBytes` |
| M4A | 語音訊息；讀不到 `moov/mvhd` 長度即回 `INVALID_MEDIA` | `limits.uploadFileMaxBytes` |
| MP3、PDF、UTF-8 文字（不含 NUL 等控制字元） | 檔案附件 | `limits.uploadFileMaxBytes` |

檔案附件的名稱取自選填標頭 `X-File-Name`（percent-encoding 的 UTF-8，例如 `encodeURIComponent("報告.pdf")`）：控制字元與 `/`、`\` 換成 `_`，最多 255 字；副檔名不符內容時補上（PDF `.pdf`、MP3 `.mp3`、文字 `.txt`，文字另接受 `.csv`、`.md`、`.log`、`.json`），未提供時用 `document.pdf`、`audio.mp3`、`text.txt`。錯誤：403（認證）、415、400 `INVALID_REQUEST`（名稱編碼）或 `INVALID_MEDIA`、413 `TOO_LARGE`、429 `RATE_LIMITED`。上傳 ID 只限機器人使用，網頁無法送出，機器人也無法送網頁的上傳。尚未以真實 LINE 帳號驗證檔案與語音實際送達（社群聊天室與 E2EE 聊天室亦同）。

加入通知的大頭照請使用 `member.pictureUrl`：有有效照片 hash 時維持 hash 網址，否則使用 `https://obs.line-scdn.net/r/g2/member/<userId>`（已以回報的成員 ID 實際取得圖片）。`pictureId` 仍可能缺省，不能以它判定沒有照片；不為加入通知額外補查成員，也不傳圖片位元組。

其餘一律回 `UNKNOWN_TYPE`：沒有登入／登出、`chat:read`（已讀回報）、`message:unsend`（收回）、`message:react`（回應）、`channels:refresh`、貼圖清單、API 連線 Bearer Token 管理。**不重播舊訊息**（機器人從「現在」開始，不會重複回應歷史；要歷史請用 `history:fetch`）；不給 `read`、`api:state`；圖片／影片等媒體位元組也無法取得（機器人只看到訊息的 `contentType`）。

**管理員 mention 授權**：成功查詢後，同一連線可在同一聊天室以 `message:send.mentions` 標記剛查得、尚未發言的管理員；格式仍為 `{ userId, start, end }`（UTF-16 字串索引，指向以 `@` 開頭的文字範圍），每則最多 20 人。此額外授權不共享給其他連線、聊天室或網頁；重新查詢一開始即撤銷舊授權（包含限流或後續失敗），只有最新查詢成功才授予新名單；過期的並行查詢回 `CHAT_ADMINS_FAILED`。斷線、登出或換帳號清除授權及舊查詢結果；已顯示訊息的寄件者仍依原有規則可被標記。舊的 `chat:admins` **請求**不再接受（`UNKNOWN_TYPE`），只保留為回應名稱。

已以隔離 LINE 回應、實際 HTTP／WS Token 認證驗證握手、完整分頁、自身成員 ID 與 mention 授權／撤銷；尚未使用真實 LINE 帳號完成聯測。

**聊天室一次性管理員權杖**：網頁開啟聊天室，在上方「搜尋」旁按「管理員權杖」，即可查看、複製或重新取得目前權杖。每個聊天室獨立，首次查詢時以 32-byte 安全亂數建立（`chatadm_` 前綴＋base64url）；`createdAt` 為 Unix 毫秒。查看／重新取得不消耗、不輪替。權杖只存於記憶體、不入日誌或瀏覽器儲存，登出、換帳號、服務重啟或聊天室從伺服器清單移除後失效。

- **WEB 與已認證 API 都能取得明文**；外掛**不用請求即會經 `/api/ws` 收到推送**，也可用 `chat:admin-token:get` 主動查詢，皆僅限 `api.chats`。網頁可查看任何已知聊天室，即使機器人 API 未啟用；網頁的明文只回要求的分頁，不隨快照或網頁廣播傳送。
- 只有 API 能兌換；取得／兌換與歷史、profile 共用每連線每秒 10 次額度。正確權杖只能成功兌換一次，並行請求只有一個成功；立即產生不同的新權杖。其他聊天室、錯誤或已使用的權杖回 `CHAT_ADMIN_TOKEN_INVALID`；格式錯誤回 `INVALID_REQUEST`，未登入／未知／未授權聊天室回 `UNKNOWN_CHAT`，產生失敗回 `CHAT_ADMIN_TOKEN_FAILED`，限流回 `RATE_LIMITED`。
- 成功只代表該權杖已消耗；**由機器人自行決定授權對象與權限**，不修改 LINE 管理員、不授予額外 API／mention 權限，也不能拿它取代連線 Bearer Token。因 API 本身可讀明文，兌換**不能證明操作者曾使用 WEB 或具有 LINE 管理員身分**。
- 網頁收到不含祕密的 `chat:admin-token:changed` 後清除舊值，視窗開啟時重新取得。關閉視窗、切換聊天、斷線與登出會清除畫面上的權杖；剪貼簿內容由使用者自行管理。

**頻率與風險**
- 每個連線受 `limits.sendsPerSecond`（≤5）限制，且所有機器人合計每分鐘不超過 `api.sendsPerMinute`；超過回 `RATE_LIMITED`。
- 機器人以**你的真人帳號**發言，頻繁或機械式的發送可能觸發 LINE 風控。請保守設定上限，並先用次要帳號。

```js
import WebSocket from "ws";
const ws = new WebSocket("ws://127.0.0.1:3789/api/ws", { headers: { Authorization: `Bearer ${process.env.LINEJS_TOKEN}` } });
let me;
ws.on("message", (data) => {
  const frame = JSON.parse(data);
  if (frame.type === "auth:ready") me = frame.profile.userId;
  if (frame.type === "message" && frame.message.senderId !== me && frame.message.text === "ping") {
    ws.send(JSON.stringify({ type: "message:send", requestId: "r1", chatId: frame.message.channelId, text: "pong" }));
  }
});
```

## 終端機介面（CLI）

不開網頁也能登入、登出與換 Token。CLI **不直接碰 `session.json`**，而是連到**正在執行**的服務：先 `GET /` 取得瀏覽器 cookie，再用同一個 WebSocket（`/ws`）與網頁同樣的流程操作，所以所有安全檢查與狀態都只有一份，網頁與 CLI 看到的登入狀態一致。服務位址取自 `config.yaml` 的 `server`（綁定 `0.0.0.0` 時改連本機迴路）。

**前置**：服務已啟動（`./linejs.sh start`，會自動安裝與建置；CLI 執行的是建置後的 `dist/`）。

```sh
npm run cli -- login     # 登入
npm run cli -- logout    # 登出
npm run cli -- token     # 重新產生機器人 API Token（加 --revoke 則撤銷）
npm run cli              # 不帶指令：顯示用法
```

> `npm run cli` 後面的 `--` 不能省，否則後面的參數會被 npm 吃掉。

**選項**：`--yes`（或 `-y`）略過確認。沒有終端機的環境（腳本、排程）無法詢問，**必須**加 `--yes`，否則會拒絕執行。`--revoke` 只能與 `token` 搭配，其他組合視為用法錯誤（結束碼 2）。

### `login`：登入並在終端機顯示 QR code

1. 連上服務；若服務還在還原 session，先等它完成。
2. 已經登入 → 印「已經登入。」與「已登入：<名稱>」後結束，不做任何事。
3. 否則發起 QR 登入，等 LINE 產生 QR code，在終端機以方塊字元畫出 QR code，**用次要帳號的 LINE** 掃描。
4. 掃描後手機會要求輸入 PIN，PIN 會印在 QR code 下方。
5. LINE 確認後印「已登入：<名稱>」並結束；網頁若開著也會同步進入聊天畫面。

- QR code 與 PIN **只畫在執行指令的那個終端機**：不寫入檔案、不入日誌，也不會廣播給網頁或其他連線（QR 的原始網址本身不會被印出）。
- 最久等 3 分鐘；失敗或逾時要重新執行（不會自動循環）。
- 網頁或另一個終端機已經在登入時，會回報「目前無法開始登入：已有登入程序在進行」，請在那邊完成。

### `logout`：登出

1. 未登入 → 印「目前沒有登入的 LINE 帳號。」，不做任何事。
2. 已登入 → 先確認：「登出會清除本機登入資料與快取，並登出此裝置；下次需要重新掃描 QR code。確定登出？(y/N)」。
3. 確認後撤銷 LINE 端登入、清除 `session.json` 與記憶體快取，印「已登出。」。若 LINE 端無法確認登出，會額外提醒到手機 LINE 的「登入中的裝置」手動移除此裝置。

### `token`：重新產生或撤銷機器人 API Token

- 需先在 `config.yaml` 啟用 `api`（見[機器人 API](#機器人-apiapiws)），否則回「機器人 API 未啟用」。
- 已有 Token 時先確認：「目前的 Token 會立即失效，使用它的機器人會被中斷連線。確定重新產生？」。
- 新 Token **單獨印在標準輸出**，其餘訊息（說明、警告）印在標準錯誤，因此可以直接指派給變數；同一個 Token 也寫進 `config.yaml` 的 `api.token`：

  ```sh
  LINEJS_TOKEN=$(npm run -s cli -- token --yes)   # -s 讓 npm 不印自己的標頭，輸出才乾淨
  ```
- `token --revoke`：撤銷目前的 Token、不產生新的。會先確認（「撤銷後機器人會被中斷連線，且在重新產生前無法再連線。確定撤銷？」），確認後立即中斷所有機器人連線並自 `config.yaml` 移除 `api.token`；沒有 Token 時印「目前沒有 Token，不需撤銷。」並以 0 結束。
- 只有取得瀏覽器 cookie 的一般 `/ws` 連線（也就是本機 CLI）能產生／撤銷；機器人連線自己不能換 Token。Token 只會送給發出要求的那一個連線。

### 結束碼與常見訊息

| 結束碼 | 意義 |
|---|---|
| 0 | 成功；或使用者取消確認、目前未登入（`logout`）、已經登入（`login`）；或不帶指令顯示用法 |
| 1 | 失敗：連不上服務、被服務拒絕、登入失敗／逾時、API 未啟用、與服務連線中斷等 |
| 2 | 指令或選項不正確（會附用法） |

| 訊息 | 原因與處理 |
|---|---|
| 連不上服務（http://…）。請先執行 ./linejs.sh start。 | 服務沒開，或 `config.yaml` 的 `server.host`／`port` 與服務實際使用的不同 |
| 服務拒絕了連線，請確認 config.yaml 的 server.host 與 server.port。 | 連到的不是本服務（例如埠被別的程式佔用），或服務拒絕了該請求 |
| 服務與 CLI 的通訊協定版本不同… | 程式更新後沒有重建或重啟：`npm run build` 並重新啟動服務 |
| 非互動環境無法確認；若確定要執行，請加上 --yes。 | 沒有終端機卻需要確認 |
| 機器人 API 未啟用… | 依上節設定 `api.enabled` 與 `api.chats`，重啟後再試 |
| 登入失敗，請重新執行 login。 | QR 逾時、PIN 錯誤或 LINE 拒絕；重新執行 |

## 管理腳本

根目錄的 `linejs.sh` 與 `linejs.ps1` 是功能相同的兩支腳本，把常用操作收成同一組指令：`linejs.sh`（macOS／Linux，POSIX `sh`）與 `linejs.ps1`（Windows PowerShell 5.1／PowerShell 7）。可從任何目錄呼叫，腳本會先切到專案根目錄。

```sh
./linejs.sh start            # 啟動服務（前景執行，Ctrl+C 停止）
./linejs.sh stop             # 停止正在執行的服務
./linejs.sh restart          # 停止後重新啟動（沒在執行時等同 start）
./linejs.sh login            # 登入：在終端機顯示 QR code
./linejs.sh logout           # 登出並清除本機登入資料
./linejs.sh token            # 重設機器人 API Token（寫入 config.yaml）
./linejs.sh help             # 顯示用法
```

```powershell
.\linejs.ps1 start           # 其餘指令相同：stop／restart／login／logout／token／help
# 若系統禁止執行腳本：powershell -ExecutionPolicy Bypass -File .\linejs.ps1 start
```

| 指令 | 實際執行 | 說明 |
|---|---|---|
| `start` | `node dist/main.js` | 不接受參數。`node_modules` 與 `package-lock.json` 不一致（缺套件、版本不符，例如安裝中斷或 lockfile 已更新）時先 `npm ci --include=dev` 再 `npm run build`；沒有建置輸出（`dist/main.js`、`dist/web/index.html`），或原始碼（`src/`、`web/`、`package.json`、`package-lock.json`、`tsconfig.json`）比建置輸出新（例如只 `git pull` 了程式碼）時先 `npm run build`；兩者都是最新時不做任何事，直接啟動。前景執行，Ctrl+C 停止。服務已在執行時拒絕再啟動，並提示改用 `restart` |
| `stop` | `node scripts/service.mjs stop` | 不接受參數。依 `linejs.pid` 找到服務，送出結束訊號（`SIGTERM`，服務會先關閉 LINE 連線並寫好 `session.json` 再結束），最多等 20 秒；沒有在執行也回報成功 |
| `restart` | `stop` 再 `start` | 不接受參數。先停止正在執行的服務（沒有在執行就略過），再以前景啟動，接手目前這個終端機；原本那個終端機裡的服務會結束 |
| `login`／`logout`／`token` | `node scripts/cli.mjs <指令> …` | 即 `npm run cli -- <指令>`，選項（如 `--yes`）原樣傳入。**服務需已啟動**（另開一個終端機跑 `start`），細節與結束碼見[終端機介面（CLI）](#終端機介面cli)。依賴或建置已過期時不會在執行中的服務底下重新安裝或建置，而是提示先 `restart` |

- 腳本先檢查 Node.js ≥ 22 與 npm，不符就以清楚訊息中止；結束碼原樣回傳（未知指令為 2）。
- **`stop`／`restart` 怎麼找到服務**：服務啟動後把自己的 PID 寫進專案根目錄的 `linejs.pid`（權限 600、不入版控），正常結束時移除。腳本只會終止「`linejs.pid` 指向、**且命令列確實是本專案 `dist/main.js`**」的程序：PID 檔過期（服務當機沒清檔、或該 PID 已被別的程式沿用）時只會清掉檔案，不會碰那個程序。
- 在 Windows 上沒有訊號機制，`stop` 會直接結束程序（`session.json` 的寫入是原子的，不會留下寫到一半的檔案）。
- `stop` 在 20 秒內等不到服務結束時回報失敗並附上 PID，請自行檢查後手動終止，腳本不會強制殺掉。
- `token` 與 `npm run cli -- token` 一樣只把新 Token 印在標準輸出，可以直接取用：`LINEJS_TOKEN=$(./linejs.sh token --yes)`（PowerShell：`$env:LINEJS_TOKEN = .\linejs.ps1 token --yes`）。因為腳本直接呼叫 `node`，不經 `npm run`，輸出不會夾帶 npm 的標頭。
- 腳本只是上述指令的捷徑，不含任何額外權限；`session.json` 與 `config.yaml` 的處理方式完全不變。

## 建置與驗證

以下命令已提供；`npm test` 會先建置，再以隔離的假 provider 測試設定、session、登入／登出、訊息快取、歷史與發送驗證與限流、媒體路由（含 Range）、已讀、WS 安全，以及（以假的 DOM／上傳）訊息發送佇列：多檔媒體依序送出、發送進度與最後才送出草稿文字：

```sh
npm run typecheck
npm run build
npm test
npm audit
```

以上同樣在 GitHub Actions（`.github/workflows/ci.yml`）於每次 push／PR 時以乾淨安裝自動執行（Node 22：`npm ci --include=dev`、typecheck、test、`npm audit --audit-level=high`）。

測試使用 `node --test` 與 Mock Provider；Mock 不代替真實 LINE 驗收。以真實帳號驗證時，請用次要帳號。

## 授權

本專案修改自 [LINE.js](https://github.com/JS-PACKAGE/LINE.js)，採 **Apache-2.0**，以根目錄 [LICENSE](../LICENSE) 為準，修改內容見 [NOTICE](../NOTICE)。使用的套件 **@evex/linejs** 與 **@evex/linejs-types** 採 **MIT**，其授權獨立於本作品，詳見[上游授權](https://github.com/evex-dev/linejs/blob/v3.5.0/LICENSE)。不發布 npm／JSR 套件。
