use mani;
CREATE TABLE bookings (
    booking_id   VARCHAR(50) PRIMARY KEY,
    booking_date DATETIME NOT NULL,
    room_no      VARCHAR(50) NOT NULL,
    user_id      VARCHAR(50) NOT NULL,

    CONSTRAINT fk_booking_user
        FOREIGN KEY (user_id)
        REFERENCES users(user_id)
        ON DELETE CASCADE
);
INSERT INTO bookings (booking_id, booking_date, room_no, user_id)
VALUES
('bk-09f3e-95hj', '2021-09-23 07:36:48', 'rm-bhf9-aerjn', '21wrcxuy-67erfn'),

('bk-34dfg-12qwe', '2021-10-05 14:22:10', 'rm-223ab-90xyz', '34kdf78s-90qwer'),

('bk-56wer-77asd', '2021-11-11 18:45:33', 'rm-889xy-22qaz', '98sd7fgh-12lkop'),

('bk-78tyu-55zxc', '2021-11-20 11:15:09', 'rm-567gh-90poi', '56dfgh89-qazxsw'),

('bk-99opl-44vbn', '2021-12-02 09:05:55', 'rm-111aa-22bb', '77tyui99-mnbvcx');


CREATE TABLE items (
    item_id    VARCHAR(50) PRIMARY KEY,
    item_name  VARCHAR(100) NOT NULL,
    item_rate  DECIMAL(10,2) NOT NULL CHECK (item_rate >= 0)
);

INSERT INTO items (item_id, item_name, item_rate)
VALUES
('itm-a9e8-q8fu', 'Tawa Paratha', 18.00),

('itm-a07vh-aer8', 'Mix Veg', 89.00),

('itm-w978-23u4', 'Paneer Butter Masala', 180.00),

('itm-k98u-90asd', 'Veg Biryani', 150.00),

('itm-45gh-77poi', 'Masala Dosa', 60.00);


CREATE TABLE booking_commercials (
    id            VARCHAR(50) PRIMARY KEY,
    booking_id    VARCHAR(50) NOT NULL,
    bill_id       VARCHAR(50) NOT NULL,
    bill_date     DATETIME NOT NULL,
    item_id       VARCHAR(50) NOT NULL,
    item_quantity DECIMAL(10,2) NOT NULL CHECK (item_quantity >= 0),

    CONSTRAINT fk_bc_booking
        FOREIGN KEY (booking_id)
        REFERENCES bookings(booking_id)
        ON DELETE CASCADE,

    CONSTRAINT fk_bc_item
        FOREIGN KEY (item_id)
        REFERENCES items(item_id)
        ON DELETE CASCADE
);

INSERT INTO booking_commercials
(id, booking_id, bill_id, bill_date, item_id, item_quantity)
VALUES
-- Booking in September 2021
('q34r-3q4o8-q34u', 'bk-09f3e-95hj', 'bl-0a87y-q340',
 '2021-09-23 12:03:22', 'itm-a9e8-q8fu', 3),

('q3o4-ahf32-o2u4', 'bk-09f3e-95hj', 'bl-0a87y-q340',
 '2021-09-23 12:03:22', 'itm-a07vh-aer8', 1),

-- Booking in October 2021
('134lr-oyfo8-3qk4', 'bk-34dfg-12qwe', 'bl-34qhd-r7h8',
 '2021-10-05 15:10:45', 'itm-w978-23u4', 2),

-- Booking in November 2021
('34qj-k3q4h-q34k', 'bk-56wer-77asd', 'bl-78kjh-90poi',
 '2021-11-11 19:05:10', 'itm-k98u-90asd', 1),

('98asd-qwe90-poi7', 'bk-78tyu-55zxc', 'bl-90poi-12lkj',
 '2021-11-20 11:45:00', 'itm-45gh-77poi', 4),

-- Booking in December 2021
('76poi-12lkj-90mnb', 'bk-99opl-44vbn', 'bl-76mnb-87yui',
 '2021-12-02 09:30:15', 'itm-a07vh-aer8', 2);


SELECT
    u.user_id,
    b_last.room_no
FROM users u
LEFT JOIN (
    SELECT
        booking_id,
        user_id,
        room_no,
        ROW_NUMBER() OVER (
            PARTITION BY user_id
            ORDER BY booking_date DESC
        ) AS rn
    FROM bookings
) b_last
    ON u.user_id = b_last.user_id
   AND b_last.rn = 1;

SELECT
    b.booking_id,
    SUM(bc.item_quantity * i.item_rate) AS total_billing_amount
FROM bookings b
JOIN booking_commercials bc
    ON bc.booking_id = b.booking_id
JOIN items i
    ON i.item_id = bc.item_id
WHERE b.booking_date >= '2021-11-01'
  AND b.booking_date <  '2021-12-01'
GROUP BY b.booking_id;



SELECT
    bc.bill_id,
    SUM(bc.item_quantity * i.item_rate) AS bill_amount
FROM booking_commercials bc
JOIN items i
    ON i.item_id = bc.item_id
WHERE bc.bill_date >= '2021-10-01'
  AND bc.bill_date <  '2021-11-01'
GROUP BY bc.bill_id
HAVING SUM(bc.item_quantity * i.item_rate) > 1000;

WITH item_monthly AS (
    SELECT
        DATE_TRUNC('month', bc.bill_date) AS month_start,
        bc.item_id,
        SUM(bc.item_quantity) AS total_qty
    FROM booking_commercials bc
    WHERE EXTRACT(YEAR FROM bc.bill_date) = 2021
    GROUP BY DATE_TRUNC('month', bc.bill_date), bc.item_id
),
ranked AS (
    SELECT
        im.*,
        RANK() OVER (
            PARTITION BY month_start
            ORDER BY total_qty DESC
        ) AS rnk_desc,
        RANK() OVER (
            PARTITION BY month_start
            ORDER BY total_qty ASC
        ) AS rnk_asc
    FROM item_monthly im
)
SELECT
    r.month_start,
    r.item_id,
    r.total_qty,
    CASE
        WHEN r.rnk_desc = 1 THEN 'most_ordered'
        WHEN r.rnk_asc  = 1 THEN 'least_ordered'
    END AS item_type
FROM ranked r
WHERE r.rnk_desc = 1
   OR r.rnk_asc  = 1
ORDER BY month_start, item_type;



WITH item_monthly AS (
    SELECT
        -- First day of the month as month_start
        DATE_FORMAT(bc.bill_date, '%Y-%m-01') AS month_start,
        bc.item_id,
        SUM(bc.item_quantity) AS total_qty
    FROM booking_commercials bc
    WHERE YEAR(bc.bill_date) = 2021
    GROUP BY DATE_FORMAT(bc.bill_date, '%Y-%m-01'), bc.item_id
),
ranked AS (
    SELECT
        im.*,
        RANK() OVER (
            PARTITION BY month_start
            ORDER BY total_qty DESC
        ) AS rnk_desc,
        RANK() OVER (
            PARTITION BY month_start
            ORDER BY total_qty ASC
        ) AS rnk_asc
    FROM item_monthly im
)
SELECT
    r.month_start,
    r.item_id,
    r.total_qty,
    CASE
        WHEN r.rnk_desc = 1 THEN 'most_ordered'
        WHEN r.rnk_asc  = 1 THEN 'least_ordered'
    END AS item_type
FROM ranked r
WHERE r.rnk_desc = 1
   OR r.rnk_asc  = 1
ORDER BY r.month_start, item_type;

WITH bill_amounts AS (
    SELECT
        DATE_FORMAT(bc.bill_date, '%Y-%m-01') AS month_start,
        bc.bill_id,
        b.user_id,
        SUM(bc.item_quantity * i.item_rate) AS bill_amount
    FROM booking_commercials bc
    JOIN bookings b
        ON b.booking_id = bc.booking_id
    JOIN items i
        ON i.item_id = bc.item_id
    WHERE YEAR(bc.bill_date) = 2021
    GROUP BY
        DATE_FORMAT(bc.bill_date, '%Y-%m-01'),
        bc.bill_id,
        b.user_id
),
ranked AS (
    SELECT
        ba.*,
        DENSE_RANK() OVER (
            PARTITION BY month_start
            ORDER BY bill_amount DESC
        ) AS rnk
    FROM bill_amounts ba
)
SELECT
    month_start,
    bill_id,
    user_id,
    bill_amount
FROM ranked
WHERE rnk = 2
ORDER BY month_start, bill_amount DESC;


select *
from mani.booking_commercials;

