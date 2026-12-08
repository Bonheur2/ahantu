"use client";
import { ListChecks, Trash2 } from "lucide-react";
import { useCallback, useEffect, useState } from "react";

const today = () => new Date().toLocaleDateString("en-CA"); // yyyy-mm-dd in local time

export default function DeviceTasks({ deviceId, disabled }) {
  const [tasks, setTasks] = useState([]);
  const [title, setTitle] = useState("");
  const [date, setDate] = useState("");
  const [time, setTime] = useState("");
  const [remind, setRemind] = useState(false);
  const [err, setErr] = useState(null);

  const load = useCallback(async () => {
    try {
      const res = await fetch(`/api/devices/${deviceId}/tasks`, { cache: "no-store" });
      if (res.ok) setTasks((await res.json()).tasks.reverse());
    } catch {}
  }, [deviceId]);

  useEffect(() => {
    setDate(today());
    load();
    const t = setInterval(load, 6000);
    return () => clearInterval(t);
  }, [load]);

  async function add(e) {
    e.preventDefault();
    setErr(null);
    const res = await fetch(`/api/devices/${deviceId}/tasks`, {
      method: "POST",
      headers: { "Content-Type": "application/json" },
      body: JSON.stringify({ title, date, time: time || null, remind }),
    });
    const data = await res.json().catch(() => ({}));
    if (!res.ok) return setErr(data.error || "Could not add the task.");
    setTitle(""); setTime(""); setRemind(false);
    load();
  }

  async function remove(id) {
    await fetch(`/api/devices/${deviceId}/tasks?taskId=${id}`, { method: "DELETE" });
    load();
  }

  return (
    <section className="s-card">
      <div className="s-head"><div className="s-icon"><ListChecks size={20} /></div><div><h2>Assign a task</h2><p>{disabled ? "Pair the phone first." : "It appears in the person's Today list, with an optional reminder."}</p></div></div>
      <form className="task-form" onSubmit={add}>
        <input className="s-input" placeholder="What should they do?" value={title} maxLength={200} disabled={disabled} onChange={e => setTitle(e.target.value)} />
        <div className="task-row">
          <input className="s-input" type="date" value={date} disabled={disabled} onChange={e => setDate(e.target.value)} />
          <input className="s-input" type="time" value={time} disabled={disabled} onChange={e => setTime(e.target.value)} />
        </div>
        <label className="task-check"><input type="checkbox" checked={remind} disabled={disabled || !time} onChange={e => setRemind(e.target.checked)} /> Remind them at that time</label>
        <button className="btn primary" disabled={disabled || !title.trim() || !date}>Send task</button>
        {err && <p style={{ color: "#d92d3f", fontSize: 13, margin: 0 }}>{err}</p>}
      </form>
      <div className="task-list">
        {tasks.map(t => (
          <div key={t.id} className="task-item">
            <div>
              <strong style={{ textDecoration: t.done ? "line-through" : "none" }}>{t.title}</strong>
              <small>{t.date}{t.time ? ` at ${t.time}` : ""}{t.remind ? " - reminder" : ""}</small>
            </div>
            <span className={"badge " + (t.done ? "live" : "offline")}>{t.done ? "Done" : "Open"}</span>
            <button type="button" className="task-del" onClick={() => remove(t.id)} aria-label="Delete task"><Trash2 size={15} /></button>
          </div>
        ))}
      </div>
    </section>
  );
}
