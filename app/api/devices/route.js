import { createDevice, listDevices } from "@/lib/devices";
export const dynamic = "force-dynamic";

export async function GET() {
  return Response.json({ devices: await listDevices() });
}

// Admin adds a device. The response carries the one-time pairing code for the phone app.
export async function POST(req) {
  const body = await req.json().catch(() => ({}));
  const name = String(body.name ?? "").trim().slice(0, 60);
  if (!name) return Response.json({ error: "A device name is required." }, { status: 400 });
  return Response.json({ device: await createDevice(name) }, { status: 201 });
}
