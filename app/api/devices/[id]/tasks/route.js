import { addTask, deleteTask, listTasks } from "@/lib/tasks";

// Admin only (the proxy requires the admin session outside /api/device/).
const parseId = async params => {
  const id = Number((await params).id);
  return Number.isInteger(id) ? id : null;
};

export async function GET(_req, { params }) {
  const id = await parseId(params);
  if (!id) return Response.json({ error: "invalid id" }, { status: 400 });
  return Response.json({ tasks: await listTasks(id) });
}

export async function POST(req, { params }) {
  const id = await parseId(params);
  if (!id) return Response.json({ error: "invalid id" }, { status: 400 });
  const b = await req.json().catch(() => ({}));
  const task = await addTask(id, b);
  if (!task) return Response.json({ error: "A title and a date are required." }, { status: 400 });
  return Response.json({ task });
}

export async function DELETE(req, { params }) {
  const id = await parseId(params);
  const taskId = Number(new URL(req.url).searchParams.get("taskId"));
  if (!id || !Number.isInteger(taskId)) return Response.json({ error: "invalid id" }, { status: 400 });
  await deleteTask(id, taskId);
  return Response.json({ status: "deleted" });
}
