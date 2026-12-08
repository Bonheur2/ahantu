import { regeneratePairing } from "@/lib/devices";

// New pairing code. Also disconnects the phone that was paired before (its token is replaced).
export async function POST(_req, { params }) {
  const id = Number((await params).id);
  if (!Number.isInteger(id)) return Response.json({ error: "invalid id" }, { status: 400 });
  const device = await regeneratePairing(id);
  if (!device) return Response.json({ error: "not found" }, { status: 404 });
  return Response.json({ device });
}
