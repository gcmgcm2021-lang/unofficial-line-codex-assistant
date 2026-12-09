[繁體中文](README.md) ｜ **English** ｜ [日本語](README.ja.md)

# Unofficial LINE Codex Assistant

Let Codex read and answer your LINE messages for you. Every message it wants to send is shown to you first, and goes out only after you say yes.

> **This is not an official LINE or OpenAI product.** Connecting to LINE this way may get your account restricted or suspended, so **try it with an account you don't mind losing first**.
>
> **In testing**: it hasn't been run end to end on real Codex yet. Please report any problems.

**Jump to**: [Install](#using-it-from-codex-cloud)｜[How it works](#how-it-works)｜[Make it your own](#make-it-your-own)｜[Safety](#safety-check)｜[Technical reference](docs/reference.en.md)

## Using it from Codex cloud

**You need**: a computer with Chrome, a paid ChatGPT account (Plus or higher; the free plan has no Codex cloud tasks), and the [ChatGPT desktop app](https://chatgpt.com/download) with the ChatGPT Chrome extension set up as in [this guide](https://help.openai.com/en/articles/20001277) (in the desktop app, Settings > Computer Use, install Chrome until it shows "Manage"); it clicks through the setup screens for you. No GitHub account yet? No problem: you'll be walked through signing up.

**Why copy it to your own GitHub**: so you can change how Codex works for you, and decide for yourself when to update. When the author changes the code, nothing changes on your side until you click "Sync fork", so nothing gets swapped out behind your back. Your copy is public, but your LINE login and messages never go into it; they stay only on the cloud computer for that task.

**1. Install**: in the ChatGPT desktop app, start a Work chat, type `@Chrome` and pick your Chrome, then paste this and send it.

```text
Please install Unofficial LINE Codex Assistant for me. Tell me before every click that confirms something. Whenever an email, password, verification code, or "are you human" check comes up, stop and let me fill it in myself.
1. Open https://github.com. If I have no account, open https://github.com/signup and let me sign up; if I'm not signed in, let me sign in.
2. Open https://github.com/LightChang/unofficial-line-codex-assistant and check the list next to the Fork button to see whether I've already copied it. If I have, use that copy, and if the page says it's behind, click "Sync fork" to update it. If I haven't, click "Fork" to copy it to my GitHub, keeping the same name.
3. Open https://chatgpt.com/codex. If it asks me to connect GitHub, follow the screen; for access, choose "Only select repositories" and tick only the unofficial-line-codex-assistant I just copied.
4. Go to Codex's environment settings (Environments). If there's already a line-assistant environment, skip to step 7. Otherwise create one (Create environment), name it line-assistant, and pick unofficial-line-codex-assistant as the repository.
5. Network: turn off "Enable all public internet access", turn on package managers, and add these 10 lines under "Additional allowed domains", one per line:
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
6. Leave environment variables empty. Add 3789 under HTTP Previews (used later to open the login page). Save, then click "Publish" to publish the environment.
7. Start a new task with the line-assistant environment and send "Please set up LINE for me by following this project's AGENTS.md". Once Codex starts working you're done; I'll take it from there.
```

**2. Log in to LINE**: as Codex tells you, on your computer open the **3789** page from the task's **HTTP Previews**, click the button that generates a login QR code, and scan the QR on your **computer screen** with LINE on your phone (a screenshot won't work). If a PIN is needed, it shows on that page. When you're logged in, tell Codex "done". We suggest doing the [safety check](#safety-check) before you scan.

**After that**: start a new task at chatgpt.com/codex with the `line-assistant` environment. Each new task needs one QR scan. When there's a new version, click "Sync fork" on the copy in your GitHub.

Rather not install the extension, or want to set it up step by step yourself? See [this guide](docs/codex.md) (in Chinese).

## How it works

```mermaid
flowchart LR
    GitHub["GitHub<br/>your copy"] -->|code and rules| Task
    subgraph Task["Codex cloud computer"]
        Codex["Codex"] <-->|read and send messages| Service["LINE connector"]
    end
    Service <-->|LINE only| LINE["LINE"]
```

- **GitHub** holds the code and the rules Codex follows (`AGENTS.md`). The cloud computer runs the copy in your GitHub.
- **Codex cloud computer**: Codex and the LINE connector run on the same cloud computer, and Codex reads and sends messages through the connector. Apart from the sites needed for installing, it can only reach LINE.
- **LINE**: the connector logs in with your LINE account, and messages go through LINE as usual.
- Messages Codex reads are sent to OpenAI for processing. If there's a chat you don't want Codex to see, don't ask it to read that one.

## Make it your own

To change how Codex does things, just tell it in the task, for example "no emoji in replies" or "start by listing messages I haven't answered". Ask it to put the rule into `AGENTS.md`, click "Create PR", open the link, and click "Merge pull request"; new tasks from then on follow the new way.

Your copy is public, so don't put group names, people's names, or other private details in the rules. And don't remove rules that protect you, such as "show me every message before sending".

## Safety check

This project touches your LINE account, so don't just take the instructions' word for it. Once the task is open and **before you scan the QR code**, send this to Codex:

```text
Before I log in to LINE, check this project's code for real, not just its instructions:
1. Which websites does it send data to? Apart from LINE and this computer itself, does anything go anywhere else?
2. Could my LINE login, my messages, the QR code, or the PIN be saved, uploaded, or sent anywhere else?
3. What does the start program run at the beginning of every task (scripts/codex-start.sh) actually do?
4. Are the outside components it uses pinned to fixed versions? Do any have known serious security holes?
5. What changed recently? Anything suspicious?
If you find problems, list them with evidence. If not, tell me which files you checked and what checks you ran.
```

## Safety notes

- Your LINE login is as good as your LINE account itself. Never give it to anyone.
- The cloud computer can only reach LINE and the sites needed for installing, but it isn't completely sealed off: those sites include other package and code-hosting sites, and Codex itself and any other connectors you turned on in ChatGPT aren't limited by this.
- Rules like "show me every message before sending" are instructions to Codex; Codex has no permission setting that blocks particular commands. What the program itself enforces: every message needs a preview and a one-time confirmation code before it can be sent.
- If you find a problem, please report it privately as described in the [security policy](SECURITY.md).
