import crypto from "node:crypto";

// Signed uploads: the phone / browser sends the photo straight to Cloudinary using a short-lived
// signature from here, so the API secret never leaves the server.
// Env: CLOUDINARY_CLOUD_NAME, CLOUDINARY_API_KEY, CLOUDINARY_API_SECRET
const FOLDER = "ahantu-chat";

export const cloudinaryConfigured = () =>
  Boolean(process.env.CLOUDINARY_CLOUD_NAME && process.env.CLOUDINARY_API_KEY && process.env.CLOUDINARY_API_SECRET);

export function signUpload() {
  const timestamp = Math.floor(Date.now() / 1000);
  const toSign = `folder=${FOLDER}&timestamp=${timestamp}${process.env.CLOUDINARY_API_SECRET}`;
  return {
    cloudName: process.env.CLOUDINARY_CLOUD_NAME,
    apiKey: process.env.CLOUDINARY_API_KEY,
    folder: FOLDER,
    timestamp,
    signature: crypto.createHash("sha1").update(toSign).digest("hex"),
  };
}

// Only accept image URLs that really live in our own Cloudinary account.
export function isOurImage(url) {
  const cloud = process.env.CLOUDINARY_CLOUD_NAME;
  return Boolean(cloud && typeof url === "string" && url.startsWith(`https://res.cloudinary.com/${cloud}/`) && url.length < 500);
}
