BEGIN;
SET LOCAL search_path TO travel14, public;

ALTER TABLE hotels ADD CONSTRAINT hotels_stars_range CHECK (stars BETWEEN 1 AND 5);
ALTER TABLE bookings ADD CONSTRAINT bookings_seats_range CHECK (seat_count BETWEEN 1 AND 12);
ALTER TABLE reviews ADD CONSTRAINT reviews_rating_range CHECK (rating BETWEEN 1 AND 5);

CREATE INDEX bookings_by_tour ON bookings(tour_id, status);
CREATE INDEX bookings_by_client ON bookings(client_id);
CREATE INDEX bookings_by_date ON bookings(booked_on);
CREATE INDEX payments_by_booking ON payments(booking_id);
CREATE INDEX tours_by_date ON tours(starts_on);

-- Суммируем оплаты отдельно, чтобы не умножать их на число участников.
CREATE VIEW booking_finance AS
SELECT b.*, coalesce(p.paid_kzt, 0) AS paid_kzt,
       b.total_kzt - coalesce(p.paid_kzt, 0) AS balance_kzt,
       b.total_kzt - b.unit_cost_kzt * b.seat_count AS gross_profit_kzt
FROM bookings b
LEFT JOIN (
    SELECT booking_id, sum(amount_kzt) AS paid_kzt
    FROM payments GROUP BY booking_id
) p ON p.booking_id = b.id;
COMMIT;
