-- =====================================================================
-- Music Streaming Database
-- 03_dml.sql : data changes - INSERT, UPDATE, DELETE
-- Run after 02_data.sql.
-- =====================================================================

-- ---------------------------------------------------------------------
-- INSERT: a new album and track arrive in the catalog.
-- IDs are looked up by name with subqueries instead of hard-coded numbers.
-- ---------------------------------------------------------------------
INSERT INTO albums (artist_id, genre_id, title, release_date)
VALUES (
    (SELECT artist_id FROM artists WHERE name = 'The Weeknd'),
    (SELECT genre_id  FROM genres  WHERE name = 'R&B'),
    'Dawn FM',
    DATE '2022-01-07'
);

INSERT INTO tracks (album_id, title, duration_sec, is_explicit)
VALUES ((SELECT album_id FROM albums WHERE title = 'Dawn FM'), 'Out of Time', 214, FALSE);

-- two users play the new track
INSERT INTO listens (user_id, track_id, listened_at, seconds_played)
SELECT u.user_id, t.track_id, TIMESTAMP '2026-11-28 21:15:00', 214
FROM users u, tracks t
WHERE u.username IN ('madina_s', 'emily_w')
  AND t.title = 'Out of Time';

-- ---------------------------------------------------------------------
-- UPDATE: a user buys a premium subscription
-- ---------------------------------------------------------------------
UPDATE users
SET subscription = 'premium'
WHERE username = 'madina_s';

-- UPDATE: correct a typo in a country name (example of a data fix)
UPDATE artists
SET country = 'United Kingdom'
WHERE country IN ('UK', 'England');

-- ---------------------------------------------------------------------
-- DELETE: plays shorter than 5 seconds are accidental clicks, not real plays
-- ---------------------------------------------------------------------
DELETE FROM listens
WHERE seconds_played < 5;

-- DELETE: remove a test account. Its listens are removed automatically
-- because listens.user_id has ON DELETE CASCADE.
DELETE FROM users
WHERE username = 'test_account';

-- check the result
SELECT
    (SELECT COUNT(*) FROM tracks)  AS tracks,
    (SELECT COUNT(*) FROM users)   AS users,
    (SELECT COUNT(*) FROM listens) AS listens;
