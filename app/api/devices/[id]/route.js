import { deleteDevice, renameDevice } from "@/lib/devices";

function parseId(params) {
  const id = Number(params.id);
  return Number.isInteger(id) ? id : null;
}

export async function PATCH(req, { params }) {
  const id = parseId(await params);
  if (!id) return Response.json({ error: "invalid id" }, { status: 400 });
  const body = await req.json().catch(() => ({}));
  const name = String(body.name ?? "").trim().slice(0, 60);
  if (!name) return Response.json({ error: "A device name is required." }, { status: 400 });
  const device = await renameDevice(id, name);
  if (!device) return Response.json({ error: "not found" }, { status: 404 });
  return Response.json({ device });
}

export async function DELETE(_req, { params }) {
  const id = parseId(await params);
  if (!id) return Response.json({ error: "invalid id" }, { status: 400 });
  await deleteDevice(id);
  return Response.json({ status: "deleted" });
}
