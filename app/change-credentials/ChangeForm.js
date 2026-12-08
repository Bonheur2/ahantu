"use client";
import { Eye, EyeOff } from "lucide-react";
import { useState } from "react";

export default function ChangeForm() {
  const [show, setShow] = useState(false);
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);

  async function submit(e) {
    e.preventDefault();
    const d = Object.fromEntries(new FormData(e.currentTarget));
    if (d.newPassword !== d.confirm) return setError("The new passwords do not match.");
    setBusy(true);
    setError("");
    const res = await fetch("/api/auth/change", {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ username: d.username, currentPassword: d.currentPassword, newPassword: d.newPassword }),
    });
    if (!res.ok) {
      setBusy(false);
      return setError((await res.json().catch(() => ({}))).error || "Could not save.");
    }
    window.location.href = "/";
  }

  const eye = (
    <button type="button" className="icon-btn" aria-label={show ? "Hide passwords" : "Show passwords"} onClick={() => setShow(s => !s)}>
      {show ? <EyeOff size={17} /> : <Eye size={17} />}
    </button>
  );

  return (
    <main className="login-wrap">
      <form className="login-card" onSubmit={submit}>
        <h1>Set your own login</h1>
        <p className="login-sub">You signed in with the default credentials. Choose a new username and password to continue.</p>

        <label className="login-field"><span>New username</span>
          <div className="login-input"><input name="username" autoComplete="username" required minLength={3} maxLength={40} /></div></label>
        <label className="login-field"><span>Current password</span>
          <div className="login-input"><input name="currentPassword" type={show ? "text" : "password"} autoComplete="current-password" required />{eye}</div></label>
        <label className="login-field"><span>New password</span>
          <div className="login-input"><input name="newPassword" type={show ? "text" : "password"} autoComplete="new-password" required minLength={8} placeholder="At least 8 characters, letters and numbers" /></div></label>
        <label className="login-field"><span>Confirm new password</span>
          <div className="login-input"><input name="confirm" type={show ? "text" : "password"} autoComplete="new-password" required /></div></label>

        {error && <p className="error" role="alert">{error}</p>}
        <button className="btn primary login-btn" type="submit" disabled={busy}>{busy ? "Saving..." : "Save and continue"}</button>
      </form>
    </main>
  );
}
