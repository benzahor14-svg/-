const API = 'https://discord.com/api/v10';

export class DiscordError extends Error {
  constructor(status, body) {
    super(body?.message ?? `Discord ${status}`);
    this.status = status;
    this.code = body?.code;
  }
}

export async function discord(token, method, path, body, reason) {
  const res = await fetch(API + path, {
    method,
    headers: {
      ...(token && { Authorization: `Bot ${token}` }),
      ...(body !== undefined && !(body instanceof FormData) && { 'Content-Type': 'application/json' }),
      ...(reason && { 'X-Audit-Log-Reason': encodeURIComponent(reason.slice(0, 300)).slice(0, 512) }),
      'User-Agent': 'DiscordBot (https://discord.com, 1.0)',
    },
    body: body === undefined || body instanceof FormData ? body : JSON.stringify(body),
    signal: AbortSignal.timeout(15_000),
  });
  const data = res.status === 204 ? null : await res.json().catch(() => null);
  if (!res.ok) throw new DiscordError(res.status, data);
  return data;
}

export function explain(err) {
  if (err.code === 50013 || err.code === 50001) return 'אין לי הרשאה לזה. צריך לתת לבוט את ההרשאה המתאימה, ולגרור את התפקיד שלו מעל התפקיד של המשתמש.';
  if (err.code === 10007) return 'המשתמש הזה לא נמצא בשרת.';
  if (err.code === 10026) return 'המשתמש הזה לא חסום.';
  if (err.status === 429) return 'Discord ביקש להאט. נסו שוב בעוד דקה.';
  return `הפעולה נכשלה. Discord החזיר: ${err.message}`;
}
