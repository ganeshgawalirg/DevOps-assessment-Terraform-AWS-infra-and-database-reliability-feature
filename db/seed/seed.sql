-- 5000 bookings so the planner has enough rows to bother using indexes

INSERT INTO hotel_bookings (id, org_id, hotel_id, city, checkin_date, checkout_date, amount, status, created_at)
SELECT
    gen_random_uuid(),
    (ARRAY[
        '11111111-1111-1111-1111-111111111111',
        '22222222-2222-2222-2222-222222222222',
        '33333333-3333-3333-3333-333333333333',
        '44444444-4444-4444-4444-444444444444'
    ]::uuid[])[1 + floor(random() * 4)::int],
    'HTL-' || lpad((1 + floor(random() * 200))::int::text, 4, '0'),
    (ARRAY['delhi', 'mumbai', 'bangalore', 'pune', 'jaipur', 'goa', 'chennai', 'hyderabad'])[1 + floor(random() * 8)::int],
    d.checkin,
    d.checkin + (1 + floor(random() * 5))::int,
    round((1500 + random() * 20000)::numeric, 2),
    (ARRAY['confirmed', 'pending', 'cancelled', 'completed', 'no_show'])[1 + floor(random() * 5)::int],
    now() - (random() * interval '90 days')
FROM (
    SELECT current_date + (floor(random() * 60))::int AS checkin
    FROM generate_series(1, 5000)
) d;

-- every booking gets a created event
INSERT INTO booking_events (booking_id, event_type, payload, created_at)
SELECT
    id,
    'booking_created',
    jsonb_build_object('source', 'seed', 'city', city, 'amount', amount),
    created_at
FROM hotel_bookings;

-- follow-up event based on where the booking ended up, pending ones stay as-is
INSERT INTO booking_events (booking_id, event_type, payload, created_at)
SELECT
    id,
    CASE status
        WHEN 'confirmed' THEN 'payment_captured'
        WHEN 'completed' THEN 'checked_out'
        WHEN 'cancelled' THEN 'booking_cancelled'
        WHEN 'no_show' THEN 'marked_no_show'
    END,
    jsonb_build_object('status', status),
    created_at + interval '1 hour'
FROM hotel_bookings
WHERE status <> 'pending';
