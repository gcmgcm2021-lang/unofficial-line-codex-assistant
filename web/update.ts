import { PROTOCOL_VERSION, type ServerFrame } from "../src/ws/protocol.js";

const RELOADED_KEY = "linejs-protocol-reload";

type Hello = Extract<ServerFrame, { type: "hello" }>;

export interface UpdateNotice {
  /** False when this page cannot talk to the server (protocol mismatch): the caller must stop handling frames. */
  hello(frame: Hello): boolean;
}

/**
 * The local service now runs another build than this page (it was rebuilt and restarted while the
 * tab stayed open): ask for a reload; if even the frame format changed, reload right away.
 * Everything shown is set as text.
 */
export function createUpdateNotice(root: HTMLElement): UpdateNotice {
  const text = root.querySelector<HTMLElement>("#notice-text")!;
  const action = root.querySelector<HTMLButtonElement>("#notice-action")!;
  const close = root.querySelector<HTMLButtonElement>("#notice-close")!;
  let stale = false;
  let closable: (() => void) | undefined;

  function show(message: string, options: { reload?: boolean; onClose?: () => void }): void {
    text.textContent = message;
    action.hidden = !options.reload;
    closable = options.onClose;
    close.hidden = !options.onClose;
    root.hidden = false;
  }

  action.addEventListener("click", () => location.reload());
  close.addEventListener("click", () => {
    closable?.();
    root.hidden = true;
  });

  return {
    hello(frame) {
      if (frame.protocol !== PROTOCOL_VERSION) {
        stale = true;
        // One automatic reload per server protocol; if the page is still old afterwards, say so instead of looping.
        if (sessionStorage.getItem(RELOADED_KEY) !== String(frame.protocol)) {
          sessionStorage.setItem(RELOADED_KEY, String(frame.protocol));
          location.reload();
        } else {
          show("本機服務已更新，此頁面版本不相容，請重新整理（必要時強制重新整理）。", { reload: true });
        }
        return false;
      }
      sessionStorage.removeItem(RELOADED_KEY);
      stale = frame.serverVersion !== __APP_VERSION__;
      if (stale) show(`本機服務已更新到 v${frame.serverVersion}（此頁為 v${__APP_VERSION__}），請重新整理以載入新版。`, { reload: true });
      else if (root.hidden === false && action.hidden === false) root.hidden = true;
      return true;
    },
  };
}
