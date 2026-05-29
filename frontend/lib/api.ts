const BACKEND_URL = process.env.NEXT_PUBLIC_BACKEND_URL || "http://localhost:8080";

export interface RoomAvailability {
  roomTypeId: number;
  days: Record<string, number>;
  prices: Record<string, Record<string, number>>;
}

export async function checkAvailability(startDate: string, endDate: string, roomTypeIds: number[]): Promise<RoomAvailability[]> {
  const res = await fetch(`${BACKEND_URL}/api/availability`, {
    method: "POST",
    headers: { "Content-Type": "application/json" },
    body: JSON.stringify({ startDate, endDate, roomTypeIds }),
  });
  if (!res.ok) throw new Error("Failed to fetch availability");
  return res.json();
}