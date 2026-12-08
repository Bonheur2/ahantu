import { setDeviceCredentials } from "@/lib/devices";

// Public: the device's secret token is the credential. Called right after pairing.
export async function POST(req, { params }) {
  const { token } = await params;
  const b = await req.json().catch(() => ({}));
  const r = await setDeviceCredentials(token, b.username, b.password);
  if (!r.ok) return Response.json({ error: r.error }, { status: r.status });
  return Response.json({ status: "ok" });
}
