import { deviceIdForToken } from "@/lib/messages";
import { saveMood } from "@/lib/mood";

// Public: the device's secret token is the credential.
export async function POST(req, { params }) {
  const id = await deviceIdForToken((await params).token);
  if (!id) return Response.json({ error: "device removed" }, { status: 410 });
  const b = await req.json().catch(() => ({}));
  const ok = await saveMood(id, b.day, b.mood);
  return ok ? Response.json({ status: "ok" }) : Response.json({ error: "invalid mood" }, { status: 400 });
}
