BEGIN;
CREATE SCHEMA travel14;
SET LOCAL search_path TO travel14, public;

CREATE TABLE countries (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    iso_code char(2) NOT NULL UNIQUE CHECK (iso_code ~ '^[A-Z]{2}$'),
    name text NOT NULL UNIQUE,
    region text NOT NULL,
    currency_code char(3) NOT NULL CHECK (currency_code ~ '^[A-Z]{3}$')
);
CREATE TABLE destinations (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    country_id integer NOT NULL REFERENCES countries(id),
    city text NOT NULL,
    airport_code char(3) NOT NULL UNIQUE,
    description text NOT NULL,
    UNIQUE (country_id, city)
);
CREATE TABLE clients (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    full_name text NOT NULL,
    email text NOT NULL UNIQUE CHECK (email = lower(email)),
    phone text,
    home_city text,
    joined_on date NOT NULL DEFAULT CURRENT_DATE
);
CREATE TABLE hotels (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    destination_id integer NOT NULL REFERENCES destinations(id),
    name text NOT NULL,
    stars smallint NOT NULL,
    nightly_cost numeric(12,2) NOT NULL CHECK (nightly_cost > 0),
    UNIQUE (destination_id, name),
    UNIQUE (id, destination_id)
);
CREATE TABLE flights (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    destination_id integer NOT NULL REFERENCES destinations(id),
    flight_number text NOT NULL UNIQUE,
    airline text NOT NULL,
    origin_airport char(3) NOT NULL,
    roundtrip_cost numeric(12,2) NOT NULL CHECK (roundtrip_cost > 0),
    UNIQUE (id, destination_id)
);
CREATE TABLE guides (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    destination_id integer NOT NULL REFERENCES destinations(id),
    full_name text NOT NULL,
    languages text NOT NULL,
    daily_cost numeric(12,2) NOT NULL CHECK (daily_cost >= 0),
    active boolean NOT NULL DEFAULT true,
    UNIQUE (id, destination_id)
);
CREATE TABLE transport (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    destination_id integer NOT NULL REFERENCES destinations(id),
    provider text NOT NULL,
    vehicle_type text NOT NULL,
    transfer_cost numeric(12,2) NOT NULL CHECK (transfer_cost >= 0),
    UNIQUE (id, destination_id)
);
CREATE TABLE discounts (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    code text NOT NULL UNIQUE CHECK (code = upper(code)),
    discount_pct numeric(5,2) NOT NULL CHECK (discount_pct BETWEEN 0 AND 50),
    starts_on date NOT NULL,
    ends_on date NOT NULL CHECK (ends_on >= starts_on),
    description text NOT NULL
);
CREATE TABLE tour_packages (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    destination_id integer NOT NULL REFERENCES destinations(id),
    name text NOT NULL UNIQUE,
    hotel_id integer NOT NULL,
    flight_id integer NOT NULL,
    transport_id integer NOT NULL,
    nights smallint NOT NULL CHECK (nights BETWEEN 1 AND 30),
    description text NOT NULL DEFAULT '',
    UNIQUE (id, destination_id),
    FOREIGN KEY (hotel_id, destination_id) REFERENCES hotels(id, destination_id),
    FOREIGN KEY (flight_id, destination_id) REFERENCES flights(id, destination_id),
    FOREIGN KEY (transport_id, destination_id) REFERENCES transport(id, destination_id)
);
CREATE TABLE tours (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    package_id integer NOT NULL,
    destination_id integer NOT NULL,
    guide_id integer,
    starts_on date NOT NULL,
    seats_total integer NOT NULL CHECK (seats_total > 0),
    price_kzt numeric(12,2) NOT NULL CHECK (price_kzt > 0),
    unit_cost_kzt numeric(12,2) NOT NULL CHECK (unit_cost_kzt >= 0),
    UNIQUE (package_id, starts_on),
    FOREIGN KEY (package_id, destination_id) REFERENCES tour_packages(id, destination_id),
    FOREIGN KEY (guide_id, destination_id) REFERENCES guides(id, destination_id)
);
CREATE TABLE bookings (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    client_id integer NOT NULL REFERENCES clients(id),
    tour_id integer NOT NULL REFERENCES tours(id),
    discount_id integer REFERENCES discounts(id),
    booked_on date NOT NULL DEFAULT CURRENT_DATE,
    status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','confirmed','cancelled')),
    seat_count integer NOT NULL,
    unit_price_kzt numeric(12,2) NOT NULL CHECK (unit_price_kzt > 0),
    unit_cost_kzt numeric(12,2) NOT NULL CHECK (unit_cost_kzt >= 0),
    discount_pct numeric(5,2) NOT NULL DEFAULT 0 CHECK (discount_pct BETWEEN 0 AND 50),
    total_kzt numeric(14,2) GENERATED ALWAYS AS
        (round(seat_count * unit_price_kzt * (100 - discount_pct) / 100, 2)) STORED
);
CREATE TABLE booking_participants (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    booking_id integer NOT NULL REFERENCES bookings(id),
    participant_no integer NOT NULL CHECK (participant_no BETWEEN 1 AND 12),
    full_name text NOT NULL,
    birth_date date,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    UNIQUE (booking_id, participant_no)
);
CREATE TABLE payments (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    booking_id integer NOT NULL REFERENCES bookings(id),
    amount_kzt numeric(14,2) NOT NULL CHECK (amount_kzt > 0),
    paid_on date NOT NULL DEFAULT CURRENT_DATE,
    method text NOT NULL CHECK (method IN ('card','transfer','cash')),
    reference text NOT NULL UNIQUE
);
CREATE TABLE insurance (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    participant_id integer NOT NULL UNIQUE REFERENCES booking_participants(id),
    policy_number text NOT NULL UNIQUE,
    provider text NOT NULL,
    valid_from date NOT NULL,
    valid_to date NOT NULL CHECK (valid_to >= valid_from),
    premium_kzt numeric(12,2) NOT NULL CHECK (premium_kzt > 0),
    status text NOT NULL DEFAULT 'active' CHECK (status IN ('active','cancelled'))
);
CREATE TABLE reviews (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    booking_id integer NOT NULL UNIQUE REFERENCES bookings(id),
    rating smallint NOT NULL,
    comment text NOT NULL,
    posted_on date NOT NULL DEFAULT CURRENT_DATE
);
COMMIT;
