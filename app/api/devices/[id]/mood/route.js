import { listMoods } from "@/lib/mood";

export async function GET(_req, { params }) {
  const id = Number((await params).id);
  if (!Number.isInteger(id)) return Response.json({ error: "invalid id" }, { status: 400 });
  return Response.json({ moods: await listMoods(id) });
}
