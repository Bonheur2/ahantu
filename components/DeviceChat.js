"use client";
import { ImagePlus, MessageCircle, Send, Smile } from "lucide-react";
import { Fragment, useCallback, useEffect, useRef, useState } from "react";

const EMOJIS = ["😀","😂","😊","😍","🥰","😎","🤔","😢","😭","😡","👍","👎","🙏","👏","🙌","💪","❤️","🔥","🎉","✅","❌","⚠️","📍","🚗","🏠","🏫","⏰","📞","👋","🤝","😴","🍽️"];

function dayLabel(iso) {
  const d = new Date(iso);
  const diff = Math.round((new Date().setHours(0, 0, 0, 0) - new Date(d).setHours(0, 0, 0, 0)) / 86400000);
  return diff === 0 ? "Today" : diff === 1 ? "Yesterday" : d.toLocaleDateString();
}

export default function DeviceChat({ deviceId, disabled }) {
  const [messages, setMessages] = useState([]);
  const [text, setText] = useState("");
  const [err, setErr] = useState(null);
  const [uploading, setUploading] = useState(false);
  const fileRef = useRef(null);
  const lastId = useRef(0);
  const box = useRef(null);
  const inputRef = useRef(null);
  const [picker, setPicker] = useState(false);

  const poll = useCallback(async () => {
    try {
      const res = await fetch(`/api/devices/${deviceId}/messages?after=${lastId.current}`, { cache: "no-store" });
      if (!res.ok) return;
      const { messages: fresh } = await res.json();
      if (fresh.length) {
        lastId.current = fresh[fresh.length - 1].id;
        setMessages(m => [...m, ...fresh]);
      }
    } catch {}
  }, [deviceId]);

  useEffect(() => {
    poll();
    const t = setInterval(poll, 4000);
    return () => clearInterval(t);
  }, [poll]);

  useEffect(() => { box.current?.scrollTo({ top: box.current.scrollHeight }); }, [messages]);

  async function sendPhoto(file) {
    if (!file) return;
    setErr(null);
    setUploading(true);
    try {
      const sres = await fetch(`/api/devices/${deviceId}/upload-sign`, { method: "POST" });
      const sig = await sres.json();
      if (!sres.ok) throw new Error(sig.error || "Photo sharing is not available.");
      const form = new FormData();
      form.append("file", file);
      form.append("api_key", sig.apiKey);
      form.append("timestamp", sig.timestamp);
      form.append("signature", sig.signature);
      form.append("folder", sig.folder);
      const up = await fetch(`https://api.cloudinary.com/v1_1/${sig.cloudName}/image/upload`, { method: "POST", body: form });
      const data = await up.json();
      if (!up.ok) throw new Error(data.error?.message || "Upload failed.");
      const res = await fetch(`/api/devices/${deviceId}/messages`, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ imageUrl: data.secure_url }),
      });
      if (!res.ok) throw new Error("Photo not sent.");
      poll();
    } catch (e) {
      setErr(e.message);
    } finally {
      setUploading(false);
    }
  }

  function addEmoji(em) {
    const el = inputRef.current;
    const start = el?.selectionStart ?? text.length;
    const end = el?.selectionEnd ?? text.length;
    setText(t => (t.slice(0, start) + em + t.slice(end)).slice(0, 2000));
    requestAnimationFrame(() => {
      el?.focus();
      el?.setSelectionRange(start + em.length, start + em.length);
    });
  }

  async function send(e, quick) {
    e?.preventDefault();
    const body = (quick ?? text).trim();
    if (!body) return;
    if (quick == null) setText("");
    setErr(null);
    const res = await fetch(`/api/devices/${deviceId}/messages`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ body }),
    });
    if (!res.ok) { setErr("Message not sent."); if (quick == null) setText(body); return; }
    poll();
  }

  return (
    <section className="s-card">
      <div className="s-head"><div className="s-icon"><MessageCircle size={20} /></div><div><h2>Chat</h2><p>{disabled ? "Pair the phone to chat." : "Messages show up in the phone's Chat tab."}</p></div></div>
      <div className="chat-box" ref={box}>
        {messages.length === 0 && <p className="empty">No messages yet.</p>}
        {messages.map((m, i) => (
          <Fragment key={m.id}>
          {(i === 0 || new Date(messages[i - 1].at).toDateString() !== new Date(m.at).toDateString()) && (
            <span className="chat-day" suppressHydrationWarning>{dayLabel(m.at)}</span>
          )}
          <div className={"chat-msg " + (m.sender === "admin" ? "me" : "them") + (i === 0 || messages[i - 1].sender !== m.sender || new Date(messages[i - 1].at).toDateString() !== new Date(m.at).toDateString() ? " first" : "")}>
            {m.imageUrl && <a href={m.imageUrl} target="_blank" rel="noreferrer"><img className="chat-img" src={m.imageUrl} alt="Shared photo" loading="lazy" /></a>}
            {m.body}
            <small suppressHydrationWarning>{new Date(m.at).toLocaleTimeString([], { hour: "2-digit", minute: "2-digit" })}</small>
          </div>
          </Fragment>
        ))}
      </div>
      <div className="quick-row">
        {["OK", "Call me", "Where are you?", "Well done!", "Please reply"].map(q => (
          <button key={q} type="button" disabled={disabled} onClick={() => send(null, q)}>{q}</button>
        ))}
      </div>
      {picker && (
        <div className="emoji-panel" role="listbox" aria-label="Emoji">
          {EMOJIS.map(em => <button key={em} type="button" onClick={() => addEmoji(em)}>{em}</button>)}
        </div>
      )}
      <form className="chat-form" onSubmit={send}>
        <input ref={fileRef} type="file" accept="image/*" hidden onChange={e => { sendPhoto(e.target.files?.[0]); e.target.value = ""; }} />
        <button type="button" className="btn" disabled={disabled || uploading} onClick={() => fileRef.current?.click()} aria-label="Send a photo"><ImagePlus size={15} /></button>
        <button type="button" className={"btn" + (picker ? " on" : "")} disabled={disabled} onClick={() => setPicker(p => !p)} aria-label="Emoji" aria-expanded={picker}><Smile size={15} /></button>
        <input ref={inputRef} className="s-input" value={text} maxLength={2000} disabled={disabled} placeholder="Type a message" onChange={e => setText(e.target.value)} />
        <button className="btn primary" disabled={disabled || !text.trim()}><Send size={15} /></button>
      </form>
      {err && <p style={{ color: "#d92d3f", fontSize: 13, padding: "0 22px 14px" }}>{err}</p>}
    </section>
  );
}
