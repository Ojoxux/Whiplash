import { describe, expect, it, vi } from "vitest";
import reader from "../src/calendarReader";

describe("calendar reader", () => {
  const origin = "https://yasumi-calendar-reader.example.com";

  it("returns the stored calendar from the read endpoint", async () => {
    const calendar = { closedDates: [{ date: "2026-12-01", label: "休校" }], openDates: [] };
    const get = vi.fn(async () => JSON.stringify(calendar));
    const response = await reader.fetch(new Request(`${origin}/api/calendar`), {
      CALENDAR_KV: { get },
    });

    expect(response.status).toBe(200);
    expect(await response.json()).toEqual(calendar);
    expect(get).toHaveBeenCalledWith("calendar");
  });

  it.each([
    ["PUT", "/api/calendar"],
    ["GET", "/admin"],
    ["GET", "/admin/api/calendar"],
    ["PUT", "/admin/api/calendar"],
  ])("rejects %s %s without accessing KV", async (method, pathname) => {
    const get = vi.fn();
    const response = await reader.fetch(new Request(`${origin}${pathname}`, { method }), {
      CALENDAR_KV: { get },
    });

    expect(response.status).toBe(404);
    expect(get).not.toHaveBeenCalled();
  });
});
