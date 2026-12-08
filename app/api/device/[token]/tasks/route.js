import { deviceIdForToken } from "@/lib/messages";
import { listTasks, setTaskDone } from "@/lib/tasks";

// Public: the device's secret token is the credential.
export async function GET(req, { params }) {
  const id = await deviceIdForToken((await params).token);
  if (!id) return Response.json({ error: "device removed" }, { status: 410 });
  const after = Number(new URL(req.url).searchParams.get("after")) || 0;
  return Response.json({ tasks: await listTasks(id, after) });
}

// The phone reports a task as done / not done.
export async function PATCH(req, { params }) {
  const id = await deviceIdForToken((await params).token);
  if (!id) return Response.json({ error: "device removed" }, { status: 410 });
  const b = await req.json().catch(() => ({}));
  const ok = Number.isInteger(b.id) && (await setTaskDone(id, b.id, b.done === true));
  return Response.json(ok ? { status: "ok" } : { error: "not found" }, { status: ok ? 200 : 404 });
}
