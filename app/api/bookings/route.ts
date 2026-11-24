import { NextResponse } from "next/server";
import { cookies } from "next/headers";
import { z } from "zod";
import { getUserBySession, createBooking, getUserBookings, getDb } from "@/lib/db";
import { fetchHotels, db } from "@/lib/data";

export const runtime = "nodejs";

const bookingSchema = z.object({
  hotelSlug: z.string().min(1, "Hotel is required"),
  roomId: z.string().min(1, "Room type is required"),
  checkIn: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, "Invalid check-in date"),
  checkOut: z.string().regex(/^\d{4}-\d{2}-\d{2}$/, "Invalid check-out date"),
  guests: z.coerce.number().int().min(1, "At least 1 guest is required"),
  specialRequests: z.string().max(500).optional(),
});

// Helper to push bookings to Supabase
async function pushToSupabase(b: any) {
  if (!db) return;
  try {
    await db.from("bookings").upsert({
      id: b.id,
      hotel_name: b.hotel_name,
      hotel_slug: b.hotel_slug,
      hotel_city: b.hotel_city,
      hotel_country: b.hotel_country,
      hotel_image: b.hotel_image,
      room_name: b.room_name,
      room_price: b.room_price,
      check_in: b.check_in,
      check_out: b.check_out,
      guests: b.guests,
      nights: b.nights,
      total_price: b.total_price,
      special_requests: b.special_requests,
      status: b.status,
      user_name: b.user_name,
      user_email: b.user_email,
    }, { onConflict: "id" });
  } catch (err) {
    console.warn("Could not sync booking to Supabase:", err);
  }
}

export async function GET() {
  try {
    const cookieStore = await cookies();
    const token = cookieStore.get("stayscape_session")?.value;
    if (!token) {
      return NextResponse.json({ error: "Unauthorized. Please log in." }, { status: 401 });
    }

    const user = getUserBySession(token);
    if (!user) {
      return NextResponse.json({ error: "Unauthorized. Please log in." }, { status: 401 });
    }

    const bookings = getUserBookings(user.id);

    // If Supabase is connected, auto-sync any unsynced bookings to Supabase
    if (db && bookings.length > 0) {
      for (const b of bookings) {
        await pushToSupabase(b);
      }
    }

    return NextResponse.json({ bookings });
  } catch (err) {
    console.error("GET /api/bookings error:", err);
    return NextResponse.json({ error: "Could not fetch bookings." }, { status: 500 });
  }
}

export async function POST(req: Request) {
  try {
    const cookieStore = await cookies();
    const token = cookieStore.get("stayscape_session")?.value;
    const user = token ? getUserBySession(token) : null;

    const body = await req.json().catch(() => null);
    const parsed = bookingSchema.safeParse(body);
    if (!parsed.success) {
      const msg = parsed.error.issues[0]?.message || "Invalid booking data.";
      return NextResponse.json({ error: msg }, { status: 400 });
    }

    const { hotelSlug, roomId, checkIn, checkOut, guests, specialRequests } = parsed.data;

    // Validate dates
    const checkInDate = new Date(checkIn);
    const checkOutDate = new Date(checkOut);
    const diffTime = checkOutDate.getTime() - checkInDate.getTime();
    const nights = Math.round(diffTime / (1000 * 60 * 60 * 24));

    if (isNaN(nights) || nights < 1) {
      return NextResponse.json({ error: "Check-out date must be at least 1 day after check-in." }, { status: 400 });
    }

    // Verify hotel and room
    const hotels = await fetchHotels();
    const hotel = hotels.find((h) => h.slug === hotelSlug);
    if (!hotel) {
      return NextResponse.json({ error: "Selected hotel does not exist." }, { status: 404 });
    }

    const room = hotel.rooms.find((r) => r.id === roomId);
    if (!room) {
      return NextResponse.json({ error: "Selected room does not exist for this hotel." }, { status: 404 });
    }

    if (guests > room.capacity) {
      return NextResponse.json({
        error: `This room accommodates up to ${room.capacity} guests. Please select a larger room or reduce guests.`,
      }, { status: 400 });
    }

    const totalPrice = nights * room.price;

    const booking = createBooking({
      userId: user?.id || "guest",
      userName: user?.name || "Guest Traveler",
      userEmail: user?.email || "guest@stayscape.local",
      hotelSlug: hotel.slug,
      hotelName: hotel.name,
      hotelCity: hotel.city,
      hotelCountry: hotel.country,
      hotelImage: hotel.image,
      roomId: room.id,
      roomName: room.name,
      roomPrice: room.price,
      checkIn,
      checkOut,
      guests,
      nights,
      totalPrice,
      specialRequests,
    });

    // Also sync directly to Supabase if connected
    await pushToSupabase(booking);

    return NextResponse.json({
      message: "Booking confirmed successfully!",
      booking,
    });
  } catch (err) {
    console.error("POST /api/bookings error:", err);
    return NextResponse.json({ error: "Could not create booking. Please try again." }, { status: 500 });
  }
}
