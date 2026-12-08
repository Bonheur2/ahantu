import { addMessage, listMessages } from "@/lib/messages";

// Admin only (the proxy requires the admin session for everything outside /api/device/).
const parseId = async params => {
  const id = Number((await params).id);
  return Number.isInteger(id) ? id : null;
};

export async function GET(req, { params }) {
  const id = await parseId(params);
  if (!id) return Response.json({ error: "invalid id" }, { status: 400 });
  const after = Number(new URL(req.url).searchParams.get("after")) || 0;
  return Response.json({ messages: await listMessages(id, after) });
}

export async function POST(req, { params }) {
  const id = await parseId(params);
  if (!id) return Response.json({ error: "invalid id" }, { status: 400 });
  const b = await req.json().catch(() => null);
  const message = await addMessage(id, "admin", b?.body, b?.imageUrl);
  if (!message) return Response.json({ error: "empty message" }, { status: 400 });
  return Response.json({ message });
}
