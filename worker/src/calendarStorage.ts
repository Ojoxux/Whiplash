import type { CalendarConfig } from "./calendar";

export const KV_KEY = "calendar";
const EMPTY_CONFIG: CalendarConfig = { closedDates: [], openDates: [] };

export interface CalendarStorage {
  get(key: string): Promise<string | null>;
}

export async function getCalendar(calendar: CalendarStorage): Promise<Response> {
  const raw = await calendar.get(KV_KEY);
  const body = raw ?? JSON.stringify(EMPTY_CONFIG);
  return new Response(body, {
    headers: { "content-type": "application/json; charset=utf-8" },
  });
}
