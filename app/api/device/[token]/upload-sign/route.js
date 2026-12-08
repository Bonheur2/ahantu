import { cloudinaryConfigured, signUpload } from "@/lib/cloudinary";
import { deviceIdForToken } from "@/lib/messages";

// Public: the device's secret token is the credential.
export async function POST(_req, { params }) {
  if (!(await deviceIdForToken((await params).token))) return Response.json({ error: "device removed" }, { status: 410 });
  if (!cloudinaryConfigured()) return Response.json({ error: "Photo sharing is not set up on the server." }, { status: 503 });
  return Response.json(signUpload());
}
