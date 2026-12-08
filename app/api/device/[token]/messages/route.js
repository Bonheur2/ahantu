import { addMessage, deviceIdForToken, listMessages } from "@/lib/messages";

// Public: the device's secret token is the credential (same as the location route).
export async function GET(req, { params }) {
  const { token } = await params;
  const id = await deviceIdForToken(token);
  if (!id) return Response.json({ error: "device removed" }, { status: 410 });
  const after = Number(new URL(req.url).searchParams.get("after")) || 0;
  return Response.json({ messages: await listMessages(id, after) });
}

export async function POST(req, { params }) {
  const { token } = await params;
  const id = await deviceIdForToken(token);
  if (!id) return Response.json({ error: "device removed" }, { status: 410 });
  const b = await req.json().catch(() => null);
  const message = await addMessage(id, "device", b?.body, b?.imageUrl);
  if (!message) return Response.json({ error: "empty message" }, { status: 400 });
  return Response.json({ message });
}
