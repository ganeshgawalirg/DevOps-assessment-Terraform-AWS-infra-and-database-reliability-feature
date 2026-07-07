-- covers the reporting query: equality on city first, range on created_at second
CREATE INDEX idx_bookings_city_created_at ON hotel_bookings (city, created_at);

-- events are always fetched by booking
CREATE INDEX idx_events_booking_id ON booking_events (booking_id);
