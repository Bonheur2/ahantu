import { cloudinaryConfigured, signUpload } from "@/lib/cloudinary";

// Admin only (the proxy requires the admin session outside /api/device/).
export async function POST() {
  if (!cloudinaryConfigured()) return Response.json({ error: "Photo sharing is not set up. Add the CLOUDINARY_* variables." }, { status: 503 });
  return Response.json(signUpload());
}
