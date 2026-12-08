import { deleteDeviceByToken } from "@/lib/devices";

// Public: the phone unlinks itself (removes its own record). The secret token is the credential.
export async function DELETE(_req, { params }) {
  await deleteDeviceByToken((await params).token);
  return Response.json({ status: "deleted" });
}
