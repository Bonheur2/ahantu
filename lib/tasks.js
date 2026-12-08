import { query } from "./db";

const toTask = r => ({
  id: r.id, title: r.title, date: r.due_date, time: r.due_time, remind: r.remind, done: r.done,
  at: r.created_at.toISOString(),
});

export async function listTasks(deviceId, afterId = 0) {
  const { rows } = await query("select * from device_tasks where device_id = $1 and id > $2 order by id limit 200", [deviceId, afterId]);
  return rows.map(toTask);
}

export async function addTask(deviceId, { title, date, time, remind }) {
  const t = String(title ?? "").trim().slice(0, 200);
  const d = /^\d{4}-\d{2}-\d{2}$/.test(date ?? "") ? date : null;
  const tm = /^\d{2}:\d{2}$/.test(time ?? "") ? time : null;
  if (!t || !d) return null;
  const { rows } = await query(
    "insert into device_tasks (device_id, title, due_date, due_time, remind) values ($1,$2,$3,$4,$5) returning *",
    [deviceId, t, d, tm, Boolean(remind) && Boolean(tm)]
  );
  return toTask(rows[0]);
}

export async function setTaskDone(deviceId, taskId, done) {
  const { rowCount } = await query("update device_tasks set done = $3 where id = $2 and device_id = $1", [deviceId, taskId, Boolean(done)]);
  return rowCount > 0;
}

export async function deleteTask(deviceId, taskId) {
  await query("delete from device_tasks where id = $2 and device_id = $1", [deviceId, taskId]);
}
