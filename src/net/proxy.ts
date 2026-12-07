import { EnvHttpProxyAgent, setGlobalDispatcher } from "undici";
import type { FetchLike } from "@evex/linejs/base";

/**
 * Some hosts (Codex cloud tasks, corporate networks) only reach the internet through an HTTP(S)
 * proxy named in HTTPS_PROXY / HTTP_PROXY. Node's fetch ignores those variables, and linejs talks to LINE
 * through its own undici Agent, which ignores them too. When a proxy is configured, route both through it:
 * the global dispatcher covers this service's own fetches (stickers, media), and the returned FetchLike is
 * handed to linejs. NO_PROXY is honoured. Without a proxy nothing changes and undefined is returned.
 */
export function proxyFetch(env: NodeJS.ProcessEnv = process.env): FetchLike | undefined {
  if (!(env.HTTPS_PROXY || env.https_proxy || env.HTTP_PROXY || env.http_proxy)) return undefined;
  const agent = new EnvHttpProxyAgent({ allowH2: true });
  setGlobalDispatcher(agent);
  return (request: Request) => globalThis.fetch(request, { dispatcher: agent } as RequestInit);
}
