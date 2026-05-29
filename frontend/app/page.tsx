"use client";
import { useState } from "react";
import { checkAvailability, RoomAvailability } from "@/lib/api";

export default function Home() {
  const [startDate, setStartDate] = useState("");
  const [endDate, setEndDate] = useState("");
  const [avail, setAvail] = useState<RoomAvailability[] | null>(null);
  const [loading, setLoading] = useState(false);

  const handleSearch = async () => {
    if (!startDate || !endDate) return;
    setLoading(true);
    try {
      // You'll replace these IDs with actual room types from your DB
      const roomTypeIds = [1, 2, 3];
      const result = await checkAvailability(startDate, endDate, roomTypeIds);
      setAvail(result);
    } catch (err) {
      console.error(err);
    } finally {
      setLoading(false);
    }
  };

  return (
    <main className="p-8 max-w-4xl mx-auto">
      <h1 className="text-3xl font-serif mb-6">Check Room Availability</h1>
      <div className="flex gap-4 mb-8">
        <input type="date" value={startDate} onChange={(e) => setStartDate(e.target.value)} className="border p-2 rounded" />
        <input type="date" value={endDate} onChange={(e) => setEndDate(e.target.value)} className="border p-2 rounded" />
        <button onClick={handleSearch} className="bg-blue-600 text-white px-4 py-2 rounded">
          {loading ? "Checking..." : "Search"}
        </button>
      </div>

      {avail && (
        <div>
          <h2 className="text-xl font-semibold">Availability Result</h2>
          <pre className="bg-gray-100 p-4 rounded mt-2 overflow-auto">
            {JSON.stringify(avail, null, 2)}
          </pre>
        </div>
      )}
    </main>
  );
}