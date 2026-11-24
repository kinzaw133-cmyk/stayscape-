-- ==============================================================================
-- StayScape Complete Database Schema for Supabase
-- IMPORTANT: In Supabase SQL Editor, press Ctrl+A and DELETE everything first,
-- then paste this entire script and click RUN.
-- ==============================================================================

-- ------------------------------------------------------------------------------
-- CLEANUP PREVIOUS CONFLICTING TABLES
-- ------------------------------------------------------------------------------
DROP TABLE IF EXISTS public.bookings CASCADE;
DROP TABLE IF EXISTS public.sessions CASCADE;
DROP TABLE IF EXISTS public.rooms CASCADE;
DROP TABLE IF EXISTS public.hotels CASCADE;
DROP TABLE IF EXISTS public.users CASCADE;
DROP TABLE IF EXISTS public.newsletter_subscribers CASCADE;

-- ------------------------------------------------------------------------------
-- 1. HOTELS TABLE
-- ------------------------------------------------------------------------------
CREATE TABLE public.hotels (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  slug TEXT UNIQUE NOT NULL,
  name TEXT NOT NULL,
  city TEXT NOT NULL,
  country TEXT NOT NULL,
  description TEXT NOT NULL,
  rating NUMERIC(3, 1) NOT NULL DEFAULT 5.0,
  review_count INTEGER NOT NULL DEFAULT 0,
  lat NUMERIC(10, 6) NOT NULL,
  lng NUMERIC(10, 6) NOT NULL,
  image_url TEXT NOT NULL,
  amenities TEXT[] NOT NULL DEFAULT '{}',
  published BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- ------------------------------------------------------------------------------
-- 2. ROOMS TABLE
-- ------------------------------------------------------------------------------
CREATE TABLE public.rooms (
  id TEXT PRIMARY KEY,
  hotel_id UUID NOT NULL REFERENCES public.hotels(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  price_per_night NUMERIC(10, 2) NOT NULL,
  capacity INTEGER NOT NULL DEFAULT 2,
  beds TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- ------------------------------------------------------------------------------
-- 3. NEWSLETTER SUBSCRIBERS TABLE
-- ------------------------------------------------------------------------------
CREATE TABLE public.newsletter_subscribers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT UNIQUE NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- ------------------------------------------------------------------------------
-- 4. USERS TABLE
-- ------------------------------------------------------------------------------
CREATE TABLE public.users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  email TEXT UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,
  salt TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- ------------------------------------------------------------------------------
-- 5. SESSIONS TABLE
-- ------------------------------------------------------------------------------
CREATE TABLE public.sessions (
  id TEXT PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  expires_at TIMESTAMPTZ NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- ------------------------------------------------------------------------------
-- 6. BOOKINGS TABLE
-- ------------------------------------------------------------------------------
CREATE TABLE public.bookings (
  id TEXT PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  user_name TEXT NOT NULL,
  user_email TEXT NOT NULL,
  hotel_slug TEXT NOT NULL,
  hotel_name TEXT NOT NULL,
  hotel_city TEXT NOT NULL,
  hotel_country TEXT NOT NULL,
  hotel_image TEXT NOT NULL,
  room_id TEXT NOT NULL,
  room_name TEXT NOT NULL,
  room_price NUMERIC(10, 2) NOT NULL,
  check_in DATE NOT NULL,
  check_out DATE NOT NULL,
  guests INTEGER NOT NULL,
  nights INTEGER NOT NULL,
  total_price NUMERIC(10, 2) NOT NULL,
  special_requests TEXT,
  status TEXT NOT NULL DEFAULT 'confirmed',
  created_at TIMESTAMPTZ DEFAULT now()
);

-- ------------------------------------------------------------------------------
-- INDEXES
-- ------------------------------------------------------------------------------
CREATE INDEX idx_hotels_slug ON public.hotels(slug);
CREATE INDEX idx_rooms_hotel ON public.rooms(hotel_id);
CREATE INDEX idx_sessions_user ON public.sessions(user_id);
CREATE INDEX idx_bookings_user ON public.bookings(user_id);
CREATE INDEX idx_bookings_hotel ON public.bookings(hotel_slug);

-- ------------------------------------------------------------------------------
-- ROW LEVEL SECURITY (RLS) POLICIES
-- ------------------------------------------------------------------------------
ALTER TABLE public.hotels ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.rooms ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.newsletter_subscribers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bookings ENABLE ROW LEVEL SECURITY;

CREATE POLICY "Public read published hotels" ON public.hotels FOR SELECT USING (published = true);
CREATE POLICY "Public read rooms" ON public.rooms FOR SELECT USING (true);
CREATE POLICY "Public insert newsletter" ON public.newsletter_subscribers FOR INSERT WITH CHECK (true);
CREATE POLICY "App manage users" ON public.users FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "App manage sessions" ON public.sessions FOR ALL USING (true) WITH CHECK (true);
CREATE POLICY "App manage bookings" ON public.bookings FOR ALL USING (true) WITH CHECK (true);

-- ------------------------------------------------------------------------------
-- SEED DATA (6 Hotels & 12 Rooms)
-- ------------------------------------------------------------------------------
INSERT INTO public.hotels (id, slug, name, city, country, description, rating, review_count, lat, lng, image_url, amenities, published)
VALUES
  ('11111111-1111-1111-1111-111111111111', 'aqua-bay-resort', 'Aqua Bay Resort', 'Male Atoll', 'Maldives', 'Overwater villas, a coral lagoon and a spa built on the reef.', 4.9, 812, 4.1755, 73.5093, 'https://images.unsplash.com/photo-1566073771259-6a8506099945?auto=format&fit=crop&w=1400&q=80', ARRAY['Pool', 'Spa', 'Beach Access', 'Restaurant', 'Free Wi-Fi'], true),
  ('22222222-2222-2222-2222-222222222222', 'alpine-crest-lodge', 'Alpine Crest Lodge', 'Zermatt', 'Switzerland', 'Chalet rooms beneath the Matterhorn with ski-in, ski-out access.', 4.8, 540, 46.0207, 7.7491, 'https://images.unsplash.com/photo-1520250497591-112f2f40a3f4?auto=format&fit=crop&w=1400&q=80', ARRAY['Ski Access', 'Spa', 'Restaurant', 'Bar', 'Free Wi-Fi'], true),
  ('33333333-3333-3333-3333-333333333333', 'banyan-ridge-villas', 'Banyan Ridge Villas', 'Ubud', 'Bali, Indonesia', 'Private pool villas wrapped in rice terraces and jungle.', 4.7, 396, -8.5069, 115.2625, 'https://images.unsplash.com/photo-1582719478250-c89cae4dc85b?auto=format&fit=crop&w=1400&q=80', ARRAY['Pool', 'Spa', 'Gym', 'Free Wi-Fi', 'Restaurant'], true),
  ('44444444-4444-4444-4444-444444444444', 'desert-pearl-hotel', 'Desert Pearl Hotel', 'Dubai', 'UAE', 'A skyline hotel with a rooftop pool and a private beach club.', 4.6, 1205, 25.1972, 55.2744, 'https://images.unsplash.com/photo-1542314831-068cd1dbfeeb?auto=format&fit=crop&w=1400&q=80', ARRAY['Pool', 'Gym', 'Bar', 'Airport Shuttle', 'Beach Access'], true),
  ('55555555-5555-5555-5555-555555555555', 'lakeside-serene-como', 'Lakeside Serene', 'Como', 'Italy', 'Lake-view suites, a historic garden and slow lakeside dining.', 4.7, 318, 45.8081, 9.0852, 'https://images.unsplash.com/photo-1551882547-ff40c63fe5fa?auto=format&fit=crop&w=1400&q=80', ARRAY['Restaurant', 'Bar', 'Spa', 'Free Wi-Fi'], true),
  ('66666666-6666-6666-6666-666666666666', 'himalaya-pine-retreat', 'Himalaya Pine Retreat', 'Murree', 'Pakistan', 'Hillside cottages among pine forests with mountain views.', 4.5, 214, 33.9067, 73.3943, 'https://images.unsplash.com/photo-1571896349842-33c89424de2d?auto=format&fit=crop&w=1400&q=80', ARRAY['Restaurant', 'Free Wi-Fi', 'Bar'], true);

INSERT INTO public.rooms (id, hotel_id, name, price_per_night, capacity, beds)
VALUES
  ('aqua-bay-resort-0', '11111111-1111-1111-1111-111111111111', 'Overwater Villa', 640.00, 2, '1 King Bed'),
  ('aqua-bay-resort-1', '11111111-1111-1111-1111-111111111111', 'Beach Pavilion', 410.00, 3, '1 King Bed + Sofa'),
  ('alpine-crest-lodge-0', '22222222-2222-2222-2222-222222222222', 'Mountain Chalet', 520.00, 2, '1 King Bed'),
  ('alpine-crest-lodge-1', '22222222-2222-2222-2222-222222222222', 'Family Loft', 780.00, 4, '2 Queen Beds'),
  ('banyan-ridge-villas-0', '33333333-3333-3333-3333-333333333333', 'Garden Pool Villa', 290.00, 2, '1 King Bed'),
  ('banyan-ridge-villas-1', '33333333-3333-3333-3333-333333333333', 'Ridge Suite', 460.00, 2, '1 King Bed'),
  ('desert-pearl-hotel-0', '44444444-4444-4444-4444-444444444444', 'City Deluxe', 230.00, 2, '1 King Bed'),
  ('desert-pearl-hotel-1', '44444444-4444-4444-4444-444444444444', 'Skyline Suite', 420.00, 3, '1 King Bed + Sofa'),
  ('lakeside-serene-como-0', '55555555-5555-5555-5555-555555555555', 'Lake View Room', 350.00, 2, '1 Queen Bed'),
  ('lakeside-serene-como-1', '55555555-5555-5555-5555-555555555555', 'Garden Suite', 510.00, 3, '1 King Bed + Sofa'),
  ('himalaya-pine-retreat-0', '66666666-6666-6666-6666-666666666666', 'Pine Cottage', 95.00, 2, '1 Queen Bed'),
  ('himalaya-pine-retreat-1', '66666666-6666-6666-6666-666666666666', 'Family Cottage', 160.00, 4, '2 Queen Beds');
