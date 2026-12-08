import { clientIp } from "@/lib/auth";
import { claimDevice } from "@/lib/devices";
import { createGuard } from "@/lib/guard";

const guard = createGuard("claim", 10);

// Public: the phone app trades the one-time pairing code for its secret upload token.
export async function POST(req) {
  const ip = clientIp(req);
  if (guard.locked(ip)) {
    return Response.json({ error: "Too many attempts. Try again in a few minutes." }, { status: 429 });
  }
  const b = await req.json().catch(() => ({}));
  const platform = ["android", "ios"].includes(b.platform) ? b.platform : "unknown";
  const model = String(b.model ?? "").trim().slice(0, 80) || null;

  const claimed = await claimDevice(b.code, { platform, model });
  if (!claimed) {
    guard.fail(ip);
    return Response.json({ error: "That code is not valid, or it has expired." }, { status: 404 });
  }
  guard.clear(ip);
  return Response.json({ deviceToken: claimed.deviceToken, device: { id: claimed.id, name: claimed.name } });
}
