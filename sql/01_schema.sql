-- =====================================================================
-- Music Streaming Database
-- 01_schema.sql : creates all tables, constraints and indexes
-- Run first. Safe to re-run: drops old tables before creating new ones.
-- =====================================================================

DROP TABLE IF EXISTS listens CASCADE;
DROP TABLE IF EXISTS tracks  CASCADE;
DROP TABLE IF EXISTS albums  CASCADE;
DROP TABLE IF EXISTS artists CASCADE;
DROP TABLE IF EXISTS genres  CASCADE;
DROP TABLE IF EXISTS users   CASCADE;

-- Music genres (Rock, Pop, ...)
CREATE TABLE genres (
    genre_id SERIAL PRIMARY KEY,
    name     VARCHAR(50) NOT NULL UNIQUE
);

-- Performers: solo artists and bands
CREATE TABLE artists (
    artist_id SERIAL PRIMARY KEY,
    name      VARCHAR(100) NOT NULL UNIQUE,
    country   VARCHAR(50)  NOT NULL
);

-- One artist has many albums (1:N). Genre is stored on the album level.
CREATE TABLE albums (
    album_id     SERIAL PRIMARY KEY,
    artist_id    INT          NOT NULL REFERENCES artists(artist_id) ON DELETE CASCADE,
    genre_id     INT          NOT NULL REFERENCES genres(genre_id),
    title        VARCHAR(150) NOT NULL,
    release_date DATE         NOT NULL
);

-- One album has many tracks (1:N)
CREATE TABLE tracks (
    track_id     SERIAL PRIMARY KEY,
    album_id     INT          NOT NULL REFERENCES albums(album_id) ON DELETE CASCADE,
    title        VARCHAR(150) NOT NULL,
    duration_sec INT          NOT NULL CHECK (duration_sec > 0),
    is_explicit  BOOLEAN      NOT NULL DEFAULT FALSE
);

-- Listeners of the streaming service
CREATE TABLE users (
    user_id       SERIAL PRIMARY KEY,
    username      VARCHAR(50) NOT NULL UNIQUE,
    country       VARCHAR(50) NOT NULL,
    subscription  VARCHAR(10) NOT NULL DEFAULT 'free'
                  CHECK (subscription IN ('free', 'premium')),
    registered_at DATE        NOT NULL DEFAULT CURRENT_DATE
);

-- Listening history: every row = one play of one track by one user.
-- This table connects users and tracks (many-to-many, N:M).
CREATE TABLE listens (
    listen_id      SERIAL PRIMARY KEY,
    user_id        INT       NOT NULL REFERENCES users(user_id)   ON DELETE CASCADE,
    track_id       INT       NOT NULL REFERENCES tracks(track_id) ON DELETE CASCADE,
    listened_at    TIMESTAMP NOT NULL,
    seconds_played INT       NOT NULL CHECK (seconds_played >= 0)
);

-- Indexes on foreign keys of the biggest table speed up JOINs and GROUP BY
CREATE INDEX idx_listens_user  ON listens(user_id);
CREATE INDEX idx_listens_track ON listens(track_id);
CREATE INDEX idx_listens_time  ON listens(listened_at);
