-- =====================================================================
-- Music Streaming Database
-- 04_queries.sql : analytical queries
-- Run after 03_dml.sql. Every query starts with the question it answers.
-- =====================================================================


-- =====================================================================
-- A. BASICS: WHERE, ORDER BY, DISTINCT, aggregate functions
-- =====================================================================

-- Q1. Which tracks are longer than 5 minutes? Longest first.
SELECT
    title,
    duration_sec,
    duration_sec / 60 || ':' || LPAD((duration_sec % 60)::TEXT, 2, '0') AS duration
FROM tracks
WHERE duration_sec > 300
ORDER BY duration_sec DESC;


-- Q2. From which countries do our listeners come?
SELECT DISTINCT country
FROM users
ORDER BY country;


-- Q3. Service overview: how much music was played in total?
SELECT
    COUNT(*)                                AS total_plays,
    COUNT(DISTINCT user_id)                 AS active_users,
    COUNT(DISTINCT track_id)                AS tracks_played,
    ROUND(SUM(seconds_played) / 3600.0, 1)  AS hours_listened,
    ROUND(AVG(seconds_played))              AS avg_seconds_per_play,
    MIN(listened_at)                        AS first_play,
    MAX(listened_at)                        AS last_play
FROM listens;


-- =====================================================================
-- B. JOINS, GROUP BY, HAVING
-- =====================================================================

-- Q4. Top-10 most played tracks (with artist and album).
SELECT
    t.title           AS track,
    ar.name           AS artist,
    al.title          AS album,
    COUNT(l.listen_id) AS plays
FROM listens l
JOIN tracks  t  ON t.track_id   = l.track_id
JOIN albums  al ON al.album_id  = t.album_id
JOIN artists ar ON ar.artist_id = al.artist_id
GROUP BY t.track_id, t.title, ar.name, al.title
ORDER BY plays DESC, track
LIMIT 10;


-- Q5. Artists ranked by total listening time and number of unique listeners.
SELECT
    ar.name                                  AS artist,
    COUNT(*)                                 AS plays,
    COUNT(DISTINCT l.user_id)                AS unique_listeners,
    ROUND(SUM(l.seconds_played) / 3600.0, 2) AS hours
FROM listens l
JOIN tracks  t  ON t.track_id   = l.track_id
JOIN albums  al ON al.album_id  = t.album_id
JOIN artists ar ON ar.artist_id = al.artist_id
GROUP BY ar.name
ORDER BY hours DESC;


-- Q6. Which genres have at least 30 plays?
-- WHERE filters rows BEFORE grouping, HAVING filters groups AFTER grouping.
SELECT
    g.name   AS genre,
    COUNT(*) AS plays
FROM listens l
JOIN tracks t  ON t.track_id  = l.track_id
JOIN albums al ON al.album_id = t.album_id
JOIN genres g  ON g.genre_id  = al.genre_id
GROUP BY g.name
HAVING COUNT(*) >= 30
ORDER BY plays DESC;


-- Q7. Which tracks were never played? (LEFT JOIN keeps tracks without listens)
SELECT
    t.title  AS track,
    al.title AS album
FROM tracks t
JOIN albums al       ON al.album_id = t.album_id
LEFT JOIN listens l  ON l.track_id  = t.track_id
WHERE l.listen_id IS NULL;


-- Q8. Activity of every user, including users with zero plays.
-- COUNT(l.listen_id) counts only matched rows, so inactive users get 0.
-- (COUNT(*) would give 1 for them, because LEFT JOIN still returns one row.)
SELECT
    u.username,
    u.subscription,
    COUNT(l.listen_id) AS plays,
    CASE
        WHEN COUNT(l.listen_id) >= 25 THEN 'heavy'
        WHEN COUNT(l.listen_id) >= 10 THEN 'regular'
        WHEN COUNT(l.listen_id) >= 1  THEN 'casual'
        ELSE 'inactive'
    END AS segment
FROM users u
LEFT JOIN listens l ON l.user_id = u.user_id
GROUP BY u.user_id, u.username, u.subscription
ORDER BY plays DESC;


-- =====================================================================
-- C. SUBQUERIES
-- =====================================================================

-- Q9. Tracks played more often than an average played track.
-- The inner query counts plays per track, the middle one takes their average.
SELECT
    t.title  AS track,
    COUNT(*) AS plays
FROM listens l
JOIN tracks t ON t.track_id = l.track_id
GROUP BY t.track_id, t.title
HAVING COUNT(*) > (
    SELECT AVG(cnt)
    FROM (SELECT COUNT(*) AS cnt FROM listens GROUP BY track_id) AS per_track
)
ORDER BY plays DESC;


-- Q10. Which users have listened to Queen at least once? (subquery with IN)
SELECT username, country
FROM users
WHERE user_id IN (
    SELECT l.user_id
    FROM listens l
    JOIN tracks  t  ON t.track_id   = l.track_id
    JOIN albums  al ON al.album_id  = t.album_id
    JOIN artists ar ON ar.artist_id = al.artist_id
    WHERE ar.name = 'Queen'
)
ORDER BY username;


-- Q11. The longest track on every album (correlated subquery:
-- the inner query runs for each row of the outer query, using t.album_id).
SELECT
    al.title AS album,
    t.title  AS longest_track,
    t.duration_sec
FROM tracks t
JOIN albums al ON al.album_id = t.album_id
WHERE t.duration_sec = (
    SELECT MAX(t2.duration_sec)
    FROM tracks t2
    WHERE t2.album_id = t.album_id
)
ORDER BY t.duration_sec DESC;


-- =====================================================================
-- D. CASE
-- =====================================================================

-- Q12. Skip rate by artist: how often do people skip a track (< 30 s)
-- and how often do they listen to at least 90% of it?
SELECT
    ar.name  AS artist,
    COUNT(*) AS plays,
    SUM(CASE WHEN l.seconds_played < 30 THEN 1 ELSE 0 END) AS skips,
    ROUND(100.0 * SUM(CASE WHEN l.seconds_played < 30 THEN 1 ELSE 0 END) / COUNT(*), 1)
        AS skip_rate_pct,
    ROUND(100.0 * SUM(CASE WHEN l.seconds_played >= 0.9 * t.duration_sec THEN 1 ELSE 0 END) / COUNT(*), 1)
        AS full_play_pct
FROM listens l
JOIN tracks  t  ON t.track_id   = l.track_id
JOIN albums  al ON al.album_id  = t.album_id
JOIN artists ar ON ar.artist_id = al.artist_id
GROUP BY ar.name
ORDER BY skip_rate_pct DESC;


-- Q13. At what time of day do people listen to music?
SELECT
    CASE
        WHEN EXTRACT(HOUR FROM listened_at) BETWEEN 6  AND 11 THEN '1. morning (06-11)'
        WHEN EXTRACT(HOUR FROM listened_at) BETWEEN 12 AND 17 THEN '2. afternoon (12-17)'
        WHEN EXTRACT(HOUR FROM listened_at) BETWEEN 18 AND 23 THEN '3. evening (18-23)'
        ELSE '4. night (00-05)'
    END      AS time_of_day,
    COUNT(*) AS plays
FROM listens
GROUP BY time_of_day
ORDER BY time_of_day;


-- =====================================================================
-- Helper VIEW: one row per play with all details.
-- It saves us from repeating the same 5-table JOIN in the next queries.
-- =====================================================================
CREATE OR REPLACE VIEW listen_details AS
SELECT
    l.listen_id,
    l.listened_at,
    l.seconds_played,
    u.user_id,
    u.username,
    u.subscription,
    t.track_id,
    t.title  AS track,
    t.duration_sec,
    al.title AS album,
    ar.name  AS artist,
    g.name   AS genre
FROM listens l
JOIN users   u  ON u.user_id    = l.user_id
JOIN tracks  t  ON t.track_id   = l.track_id
JOIN albums  al ON al.album_id  = t.album_id
JOIN artists ar ON ar.artist_id = al.artist_id
JOIN genres  g  ON g.genre_id   = al.genre_id;


-- =====================================================================
-- E. SET OPERATIONS: UNION, INTERSECT, EXCEPT
-- =====================================================================

-- Q14. All countries present in the service: artists' OR listeners' countries.
-- UNION removes duplicates (UNION ALL would keep them).
SELECT country FROM artists
UNION
SELECT country FROM users
ORDER BY country;


-- Q15. Users who listen to BOTH Electronic and Pop.
SELECT username FROM listen_details WHERE genre = 'Electronic'
INTERSECT
SELECT username FROM listen_details WHERE genre = 'Pop'
ORDER BY username;


-- Q16. Users who listen to Pop but NEVER to Hip-Hop.
SELECT username FROM listen_details WHERE genre = 'Pop'
EXCEPT
SELECT username FROM listen_details WHERE genre = 'Hip-Hop'
ORDER BY username;


-- =====================================================================
-- F. WINDOW FUNCTIONS: ROW_NUMBER, RANK, DENSE_RANK, PARTITION BY, LAG
-- =====================================================================

-- Q17. Track chart: ROW_NUMBER vs RANK vs DENSE_RANK side by side.
-- For tracks with equal plays:
--   ROW_NUMBER -> always unique numbers 1,2,3,4 (ties broken by title)
--   RANK       -> same rank, then a gap:      1,2,2,4
--   DENSE_RANK -> same rank, no gap:          1,2,2,3
WITH track_plays AS (
    SELECT track, artist, COUNT(*) AS plays
    FROM listen_details
    GROUP BY track_id, track, artist
)
SELECT
    track,
    artist,
    plays,
    ROW_NUMBER() OVER (ORDER BY plays DESC, track) AS row_num,
    RANK()       OVER (ORDER BY plays DESC)        AS rnk,
    DENSE_RANK() OVER (ORDER BY plays DESC)        AS dense_rnk
FROM track_plays
ORDER BY row_num;


-- Q18. Top-2 tracks in every genre.
-- PARTITION BY genre restarts the numbering for each genre.
-- A window function cannot be used in WHERE, so we filter in the outer query.
WITH genre_track_plays AS (
    SELECT genre, track, artist, COUNT(*) AS plays
    FROM listen_details
    GROUP BY genre, track_id, track, artist
),
ranked AS (
    SELECT *,
           ROW_NUMBER() OVER (PARTITION BY genre ORDER BY plays DESC, track) AS position
    FROM genre_track_plays
)
SELECT genre, position, track, artist, plays
FROM ranked
WHERE position <= 2
ORDER BY genre, position;


-- Q19. Favourite artist of every user.
-- RANK (not ROW_NUMBER) so that if two artists are tied, both are shown.
WITH user_artist_plays AS (
    SELECT username, artist, COUNT(*) AS plays
    FROM listen_details
    GROUP BY username, artist
)
SELECT username, artist AS favourite_artist, plays
FROM (
    SELECT *,
           RANK() OVER (PARTITION BY username ORDER BY plays DESC) AS rnk
    FROM user_artist_plays
) AS ranked
WHERE rnk = 1
ORDER BY username, artist;


-- Q20. Weekly plays: running total and change compared to the previous week.
-- SUM() OVER (ORDER BY ...) = cumulative sum, LAG() = value from previous row.
WITH weekly AS (
    SELECT DATE_TRUNC('week', listened_at)::DATE AS week_start,
           COUNT(*) AS plays
    FROM listens
    GROUP BY week_start
)
SELECT
    week_start,
    plays,
    SUM(plays) OVER (ORDER BY week_start)       AS running_total,
    plays - LAG(plays) OVER (ORDER BY week_start) AS change_vs_prev_week
FROM weekly
ORDER BY week_start;


-- =====================================================================
-- G. CONCLUSION
-- =====================================================================

-- Q21. Do premium users listen more and skip less than free users?
SELECT
    u.subscription,
    COUNT(DISTINCT u.user_id)                                    AS users,
    COUNT(l.listen_id)                                           AS plays,
    ROUND(COUNT(l.listen_id)::NUMERIC / COUNT(DISTINCT u.user_id), 1) AS plays_per_user,
    ROUND(100.0 * SUM(CASE WHEN l.seconds_played < 30 THEN 1 ELSE 0 END)
          / NULLIF(COUNT(l.listen_id), 0), 1)                    AS skip_rate_pct
FROM users u
LEFT JOIN listens l ON l.user_id = u.user_id
GROUP BY u.subscription
ORDER BY u.subscription;
