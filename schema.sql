-- ============================================
-- HOTEL ENGINE SCHEMA (Beds24 Integration)
-- Run this on a fresh PostgreSQL database
-- ============================================

-- Enable UUID extension (optional, for idempotency keys as UUIDs)
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- 1. Hotels (multi-tenant ready)
CREATE TABLE hotels (
    id SERIAL PRIMARY KEY,
    name TEXT NOT NULL,
    beds24_api_key TEXT NOT NULL,
    beds24_property_id INT NOT NULL,
    currency TEXT DEFAULT 'INR',
    timezone TEXT DEFAULT 'Asia/Kolkata',
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. Rooms (maps to Beds24 room_type_id)
CREATE TABLE rooms (
    id SERIAL PRIMARY KEY,
    hotel_id INT REFERENCES hotels(id) ON DELETE CASCADE,
    beds24_room_type_id INT NOT NULL,
    name TEXT NOT NULL,
    description TEXT,
    images TEXT[],
    max_occupancy INT,
    sort_order INT DEFAULT 0,
    is_active BOOLEAN DEFAULT true,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. Rate Plans
CREATE TABLE rate_plans (
    id SERIAL PRIMARY KEY,
    hotel_id INT REFERENCES hotels(id) ON DELETE CASCADE,
    beds24_rate_plan_id INT NOT NULL,
    name TEXT NOT NULL,
    is_default BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 4. Dynamic Prices (owner overrides)
CREATE TABLE dynamic_prices (
    id SERIAL PRIMARY KEY,
    room_id INT REFERENCES rooms(id) ON DELETE CASCADE,
    date DATE NOT NULL,
    price_inr INT NOT NULL,
    updated_by TEXT DEFAULT 'owner',
    synced_to_beds24 BOOLEAN DEFAULT false,
    synced_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    UNIQUE(room_id, date)
);

-- 5. Blackouts (maintenance blocks)
CREATE TABLE blackouts (
    id SERIAL PRIMARY KEY,
    room_id INT REFERENCES rooms(id) ON DELETE CASCADE,
    start_date DATE NOT NULL,
    end_date DATE NOT NULL,
    reason TEXT,
    synced_to_beds24 BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 6. Bookings (local cache + idempotency)
CREATE TABLE bookings (
    id SERIAL PRIMARY KEY,
    hotel_id INT REFERENCES hotels(id) ON DELETE CASCADE,
    beds24_booking_id INT UNIQUE,
    idempotency_key TEXT UNIQUE NOT NULL,
    room_id INT REFERENCES rooms(id),
    guest_name TEXT,
    guest_email TEXT,
    guest_phone TEXT,
    check_in DATE NOT NULL,
    check_out DATE NOT NULL,
    total_price_inr INT,
    status TEXT DEFAULT 'pending',   -- pending, confirmed, cancelled, failed
    payment_status TEXT DEFAULT 'unpaid',
    razorpay_payment_id TEXT,
    synced_to_beds24 BOOLEAN DEFAULT false,
    beds24_response JSONB,
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 7. Webhook Events (incoming from Beds24)
CREATE TABLE webhook_events (
    id SERIAL PRIMARY KEY,
    hotel_id INT REFERENCES hotels(id) ON DELETE CASCADE,
    event_type TEXT,
    beds24_payload JSONB NOT NULL,
    received_at TIMESTAMPTZ DEFAULT NOW(),
    processed BOOLEAN DEFAULT false,
    processed_at TIMESTAMPTZ
);

-- 8. Sync Queue (outgoing retries to Beds24)
CREATE TABLE sync_queue (
    id SERIAL PRIMARY KEY,
    hotel_id INT REFERENCES hotels(id) ON DELETE CASCADE,
    action TEXT NOT NULL,   -- update_price, block_room, create_booking
    payload JSONB NOT NULL,
    attempts INT DEFAULT 0,
    last_attempt_at TIMESTAMPTZ,
    status TEXT DEFAULT 'pending',  -- pending, success, failed
    created_at TIMESTAMPTZ DEFAULT NOW()
);

-- ============================================
-- INDEXES (for performance)
-- ============================================

CREATE INDEX idx_rooms_hotel_id ON rooms(hotel_id);
CREATE INDEX idx_rate_plans_hotel_id ON rate_plans(hotel_id);
CREATE INDEX idx_dynamic_prices_room_date ON dynamic_prices(room_id, date);
CREATE INDEX idx_blackouts_dates ON blackouts(start_date, end_date);
CREATE INDEX idx_bookings_dates ON bookings(check_in, check_out);
CREATE INDEX idx_bookings_idempotency ON bookings(idempotency_key);
CREATE INDEX idx_bookings_hotel_status ON bookings(hotel_id, status);
CREATE INDEX idx_webhook_events_unprocessed ON webhook_events(processed) WHERE processed = false;
CREATE INDEX idx_sync_queue_pending ON sync_queue(status) WHERE status = 'pending';