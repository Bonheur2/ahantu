import { clientIp } from "@/lib/auth";
import { loginDevice } from "@/lib/devices";
import { createGuard } from "@/lib/guard";

const guard = createGuard("device-login", 8);

// Public: sign in with the username + password chosen after pairing.
export async function POST(req) {
  const ip = clientIp(req);
  if (guard.locked(ip)) return Response.json({ error: "Too many attempts. Try again in a few minutes." }, { status: 429 });
  const b = await req.json().catch(() => ({}));
  const platform = ["android", "ios"].includes(b.platform) ? b.platform : "unknown";
  const model = String(b.model ?? "").trim().slice(0, 80) || null;
  const found = await loginDevice(b.username, b.password, { platform, model });
  if (!found) {
    guard.fail(ip);
    return Response.json({ error: "Incorrect username or password." }, { status: 401 });
  }
  guard.clear(ip);
  return Response.json({ deviceToken: found.deviceToken, device: { id: found.id, name: found.name } });
}
