import { getCalendar, type CalendarStorage } from "./calendarStorage";

interface Env {
  CALENDAR_KV: CalendarStorage;
}

export default {
  async fetch(request: Request, env: Env): Promise<Response> {
    if (request.method === "GET" && new URL(request.url).pathname === "/api/calendar") {
      return getCalendar(env.CALENDAR_KV);
    }
    return new Response("not found", { status: 404 });
  },
};
