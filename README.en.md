[繁體中文](README.md) ｜ **English** ｜ [日本語](README.ja.md)

# Unofficial LINE Codex Assistant

Let Codex manage your LINE messages: in an OpenAI Codex cloud task it finds chats, reads messages, and drafts replies, and every message is sent only after you confirm it. It can also run on your own computer as a LINE web client.

> **Unofficial project**, not affiliated with LINE or OpenAI. It uses unofficial LINE APIs and may cause account restrictions or bans; **try it with a secondary account first**.
>
> **In testing**: the Codex cloud flow has not yet been run end to end on real Codex; see the parts of [docs/codex.md](docs/codex.md) marked 「尚未實測」 (not yet tested).

**Quick navigation**: [Using it from Codex cloud](#using-it-from-codex-cloud)｜[Security self-check](#security-self-check-recommended-before-logging-in)｜[Features](#features)｜[Running on your own computer](#running-on-your-own-computer)｜[Security notes](#security-notes)｜[Technical reference](docs/reference.en.md)｜[Security policy](SECURITY.md)

## Using it from Codex cloud

No computer of your own needed: in a cloud task on [chatgpt.com/codex](https://chatgpt.com/codex), Codex finds chats, reads messages, and drafts replies for you (every message is sent only after you confirm it). Requires a paid ChatGPT plan (Plus or higher).

1. **Fork** this repo to your GitHub account.
2. Create a Codex environment with your fork as the repository. Network: turn off "Enable all public internet access", turn on package managers, and add these 10 lines under "Additional allowed domains" (exact hostnames; `npm.jsr.io` is required for installing). Save and Publish.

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

3. Start a new task in that environment and send "Set up LINE for me". Codex installs, builds, and starts the service itself.
4. When Codex pastes a QR code drawn in text into its reply, view it on a **computer** and scan the screen with LINE on your phone (LINE does not accept a phone screenshot or an image picked from the album for login). Reply "scanned" when done; if a PIN is needed, Codex tells you.

You do not need to scan again within the same task; each new task needs one scan.

**Updating**: click **Sync fork** on your fork's GitHub page; new tasks use the new version.

Details, caveats, and advanced settings: [docs/codex.md](docs/codex.md) (Traditional Chinese).

## Security self-check (recommended before logging in)

This project touches your LINE account, so do not rely on this README alone. After the task starts and **before you scan the QR code**, send this to Codex so it inspects the code itself:

```text
Before I log in to LINE, use your tools to actually inspect this repo instead of quoting the README:
1. Which URLs do src, web, scripts and package.json connect to? Apart from LINE's domains and local 127.0.0.1, is any data sent anywhere else?
2. Can session.json (the login data), message contents, the QR code or the PIN end up in logs, files, git, or anywhere else?
3. What do the start script (scripts/codex-start.sh) and the npm install actually run? Do any dependencies have install scripts?
4. Are all dependency versions pinned? Run npm audit: any high or critical vulnerabilities?
5. What did the recent commits change, and is anything suspicious?
List any problems with evidence; if there are none, say which files you checked and which commands you ran.
```

A second layer of protection: an environment set up as in "Using it from Codex cloud" only allows the hosts above and package managers, which greatly narrows where code can connect. It is not full isolation: the package-manager defaults also include other package and code-hosting domains. Report problems privately as described in [SECURITY.md](SECURITY.md).

## Features

- **Codex as your operator**: find chats, read recent messages, check unread chats, and draft replies that are sent only after you confirm. Reading never sends read receipts.
- **Web client**: QR login, chat and friend lists, live and historical messages, sending text/images/videos/stickers, inline display of received images/GIFs/videos/voice messages, read and unread status, @mentions, replies, reactions, unsending, message search, desktop notifications, a mobile layout, and PWA installation.
- **Bot API** (`/api/ws`, off by default) and a **terminal CLI**.

See the [technical reference](docs/reference.en.md) for detailed behavior and limits.

## Running on your own computer

Requires Node.js **≥ 22** and npm.

```sh
git clone https://github.com/<your-account>/unofficial-line-codex-assistant.git
cd unofficial-line-codex-assistant
./linejs.sh start        # Windows: .\linejs.ps1 start; runs in the foreground, so use another terminal for the commands below; installs and builds automatically when needed
```

Open `http://127.0.0.1:3789`, click 「產生登入 QR code」 (Generate login QR code), scan it with LINE on your phone, and enter the PIN shown on the page.

```sh
./linejs.sh stop         # stop the service
./linejs.sh restart      # restart
./linejs.sh login        # log in with a QR code shown in the terminal (service must be running)
./linejs.sh logout       # log out and delete local login data
./linejs.sh help         # show usage
```

Codex (or another agent that reads AGENTS.md) on your computer can also operate LINE through `node scripts/agent.mjs`; see [AGENTS.md](AGENTS.md) (in Chinese) for the rules. Configuration, the bot API, and the CLI are covered in the [technical reference](docs/reference.en.md).

## Security notes

- `session.json` (login data) is a credential for your entire LINE account: keep it at mode `600`, never commit or share it.
- Once the bot API is enabled, `config.yaml` contains a plaintext token; never commit or share it either.
- The service listens only on `127.0.0.1` by default. The web interface has no password, so changing the listen address lets anyone who can reach it operate your LINE account.
- See [docs/codex.md](docs/codex.md) (in Chinese) for cloud caveats and [SECURITY.md](SECURITY.md) for reporting vulnerabilities.

## Development and licensing

See [AGENTS.md](AGENTS.md) (in Chinese) for engineering and security rules.

This project is a modified version of [LINE.js](https://github.com/JS-PACKAGE/LINE.js), licensed under **Apache-2.0** as specified by the root [LICENSE](LICENSE); see [NOTICE](NOTICE) for the changes. The packages **@evex/linejs** and **@evex/linejs-types** are licensed under **MIT**, independently of this work; see the [upstream license](https://github.com/evex-dev/linejs/blob/v3.5.0/LICENSE). No npm/JSR package is published.
