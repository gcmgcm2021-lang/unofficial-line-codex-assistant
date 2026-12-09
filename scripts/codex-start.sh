#!/bin/sh
# Codex 雲端任務的啟動腳本：Codex 依 AGENTS.md 在每個任務（與每次回覆前服務沒在跑時）執行。安裝依賴、建置、
# 還原 LINE 登入、在背景啟動服務，最後把狀態印給 Codex。可重複執行：服務已在跑就只回報狀態。
# 本機請用 ./linejs.sh start，不要用這個腳本。
#
# 登入資料：session.json 不存在、或裡面沒有登入 token 時，從雲端環境變數 LINE_SESSION_B64（session.json 的
# base64）還原；服務若已在沒有登入資料的情況下啟動，先停掉再還原、重啟。session.json 有 token 就沿用
# （同一台 VM 閒置後恢復，或在雲端重新掃碼過），因為服務會把 LINE 輪換後的新 token 寫回這個檔。
# 標準輸出給 Codex 讀；每一步的判斷附時間追加到 cloud-setup.log（不含憑證內容）。
set -u
# Logs, the restored session.json and anything else written here stay private to this user.
umask 077

cd "$(dirname "$0")/.." || exit 0

LOG=linejs.log
SETUP_LOG=cloud-setup.log

say() { echo "[line-assistant] $*"; log "$*"; }
log() { echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) $*" >> "$SETUP_LOG"; }

# 0 when session.json holds a LINE auth token.
has_token() {
  [ -s session.json ] && node -e 'const d=JSON.parse(require("fs").readFileSync("session.json","utf8")); process.exit(typeof d.userAuthToken==="string" && d.userAuthToken ? 0 : 1)' 2>/dev/null
}

running() { node scripts/service.mjs running 2>/dev/null; }

# Some cloud images leave npm's default cache folder unwritable, which fails npm ci: use a private one in /tmp then.
npm_cache=$(npm config get cache 2>/dev/null)
writable() { mkdir -p "$1" 2>/dev/null && touch "$1/.line-assistant-check" 2>/dev/null && rm -f "$1/.line-assistant-check"; }
if ! writable "$npm_cache" || { [ -d "$npm_cache/_cacache" ] && ! writable "$npm_cache/_cacache"; }; then
  export npm_config_cache="/tmp/line-assistant-npm-cache-$(id -u)"
  log "npm cache ${npm_cache:-unset} not writable; using ${npm_config_cache}"
fi

session_b64_raw=${LINE_SESSION_B64:-}
log "---- hook start pid=$$ env_len=${#session_b64_raw} session_bytes=$(wc -c 2>/dev/null < session.json || echo none)"

# The setup log holds install and build output only (no LINE data): show its end so Codex need not go and read it.
tail_log() {
  tail -20 "$SETUP_LOG" | while IFS= read -r line; do say "  ${line}"; done
}

if ! running >/dev/null; then
  status=0
  node scripts/service.mjs ready >>"$SETUP_LOG" 2>&1 || status=$?
  if [ "$status" -ne 0 ] && [ "$status" -ne 3 ]; then
    log "npm ci"
    if ! npm ci --include=dev >>"$SETUP_LOG" 2>&1; then
      say "npm ci 失敗，服務沒有啟動。紀錄最後 20 行："
      tail_log
      exit 0
    fi
  fi
  if [ "$status" -ne 0 ]; then
    log "npm run build"
    if ! npm run build >>"$SETUP_LOG" 2>&1; then
      say "建置失敗，服務沒有啟動。紀錄最後 20 行："
      tail_log
      exit 0
    fi
  fi
fi

# The address the service listens on, from config.yaml (a wildcard bind is reached on loopback).
addr=$(node --input-type=module -e '
  const { loadConfig } = await import("./dist/config.js");
  const { host, port } = (await loadConfig()).server;
  const h = ["0.0.0.0", "::", ""].includes(host) ? "127.0.0.1" : host;
  console.log(`${h.includes(":") ? `[${h}]` : h}:${port}`);' 2>/dev/null) || addr=127.0.0.1:3789
[ -n "$addr" ] || addr=127.0.0.1:3789

# Tolerate a value pasted together with its own name ("LINE_SESSION_B64=…") and stray whitespace.
session_b64=$(printf '%s' "$session_b64_raw" | tr -d ' \t\r\n')
session_b64=${session_b64#LINE_SESSION_B64=}
restored=0

if has_token; then
  log "session.json has a token; keeping it"
elif [ -z "$session_b64" ]; then
  log "no LINE_SESSION_B64 and no usable session.json; QR login will be needed"
else
  if pid=$(running); then
    log "service ${pid} runs without a token; stopping it to restore"
    node scripts/service.mjs stop >>"$SETUP_LOG" 2>&1
    if running >/dev/null; then
      say "舊服務沒有停止，略過還原登入資料，避免被它寫回的檔案覆蓋。詳情：${SETUP_LOG}"
      session_b64=""
    fi
  fi
  if [ -z "$session_b64" ]; then
    :
  elif printf '%s' "$session_b64" | base64 -d > session.json.restore 2>/dev/null \
    && node -e 'const d=JSON.parse(require("fs").readFileSync("session.json.restore","utf8")); process.exit(typeof d.userAuthToken==="string" && d.userAuthToken ? 0 : 1)' 2>/dev/null; then
    mv session.json.restore session.json
    chmod 600 session.json
    restored=1
    say "已從環境變數 LINE_SESSION_B64 還原 LINE 登入資料（$(wc -c < session.json) bytes）。"
  else
    rm -f session.json.restore
    say "LINE_SESSION_B64 無法還原（base64 解不開、不是 JSON，或裡面沒有 userAuthToken），改用 QR 登入。長度 ${#session_b64}。"
  fi
fi

if pid=$(running); then
  say "服務已在執行（PID ${pid}）。"
else
  # Background processes may not survive between turns; running this script again starts the service again.
  nohup node dist/main.js >>"$LOG" 2>&1 &
  log "started service pid=$!"
  if ! curl -s -o /dev/null --noproxy '*' --retry 30 --retry-delay 1 --retry-connrefused "http://${addr}/"; then
    say "服務沒有回應。詳情：tail -50 ${LOG}"
    exit 0
  fi
  say "服務已啟動：http://${addr}（日誌：${LOG}）"
fi

# Can this environment reach LINE at all? Any HTTP answer from LINE counts; a blocked domain makes the
# egress proxy refuse the CONNECT, so curl fails. An environment without the LINE hosts allowed fails here.
if ! curl -s -o /dev/null --max-time 10 https://legy.line-apps.com/; then
  say "連不到 LINE（legy.line-apps.com）：這個雲端環境的網路設定沒有允許 LINE 網域，無法登入。"
  say "請依 AGENTS.md〈首次設定：網路〉帶使用者在環境設定加入 LINE 網域、重新發布環境，再開新任務。"
  exit 0
fi

state=$(node scripts/agent.mjs status 2>&1)
say "LINE 狀態：${state}"
case "$state" in
  *'"signedIn":true'*)
    say "LINE 已登入。用 node scripts/agent.mjs 操作（chats／history／send），規則見 AGENTS.md。"
    ;;
  *'"loggingIn":true'*)
    say "服務正在進行 QR 登入（上一個 login 還沒結束），約 3 分鐘後再用 node scripts/agent.mjs status 查。"
    ;;
  *'錯誤：'*)
    say "無法取得 LINE 登入狀態（服務還在啟動或回應太慢）。稍後用 node scripts/agent.mjs status 再查；這不代表登入資料失效。"
    ;;
  *)
    say "LINE 尚未登入。安裝與還原紀錄：${SETUP_LOG}"
    say "需要登入時請依 AGENTS.md〈QR 登入〉進行。"
    if [ "$restored" = 1 ]; then
      say "LINE_SESSION_B64 有設定但登入已失效：登入完成後提醒使用者，要恢復新任務自動登入，需在自己電腦重新登入後更新這個值（docs/codex.md〈進階〉）。"
    fi
    ;;
esac
exit 0
