"""
Generates sql/02_data.sql for the Music Streaming Database.

Catalog (artists, albums, tracks) is based on real, publicly known releases.
Users and listening history are synthetic. A fixed random seed makes the
output identical on every run, so query results in the README stay valid.

Usage:  python tools/generate_data.py > sql/02_data.sql
"""
import random
from datetime import datetime, timedelta

random.seed(2026)

GENRES = ["Rock", "Electronic", "Pop", "Hip-Hop", "Jazz", "R&B"]

ARTISTS = [  # (name, country)
    ("Queen", "United Kingdom"),
    ("Daft Punk", "France"),
    ("Adele", "United Kingdom"),
    ("Eminem", "USA"),
    ("Kendrick Lamar", "USA"),
    ("Miles Davis", "USA"),
    ("The Weeknd", "Canada"),
]

ALBUMS = [  # (artist_id, genre_id, title, release_date)
    (1, 1, "A Night at the Opera", "1975-11-21"),
    (1, 1, "News of the World", "1977-10-28"),
    (2, 2, "Discovery", "2001-03-12"),
    (2, 2, "Random Access Memories", "2013-05-17"),
    (3, 3, "21", "2011-01-24"),
    (3, 3, "25", "2015-11-20"),
    (4, 4, "The Marshall Mathers LP", "2000-05-23"),
    (4, 4, "The Eminem Show", "2002-05-26"),
    (5, 4, "DAMN.", "2017-04-14"),
    (6, 5, "Kind of Blue", "1959-08-17"),
    (7, 6, "After Hours", "2020-03-20"),
]

# (album_id, title, duration_sec, is_explicit, popularity_weight)
TRACKS = [
    (1, "Bohemian Rhapsody", 355, False, 9),
    (1, "You're My Best Friend", 170, False, 3),
    (1, "Love of My Life", 219, False, 3),
    (2, "We Will Rock You", 122, False, 6),
    (2, "We Are the Champions", 179, False, 5),
    (3, "One More Time", 320, False, 6),
    (3, "Digital Love", 298, False, 3),
    (3, "Harder, Better, Faster, Stronger", 224, False, 5),
    (4, "Get Lucky", 369, False, 8),
    (4, "Instant Crush", 337, False, 3),
    (5, "Rolling in the Deep", 228, False, 6),
    (5, "Someone Like You", 285, False, 7),
    (5, "Set Fire to the Rain", 242, False, 4),
    (6, "Hello", 295, False, 5),
    (6, "When We Were Young", 290, False, 0),   # never played on purpose
    (7, "The Real Slim Shady", 284, True, 6),
    (7, "Stan", 404, True, 4),
    (8, "Without Me", 290, True, 7),
    (8, "Sing for the Moment", 339, True, 2),
    (9, "HUMBLE.", 177, True, 7),
    (9, "DNA.", 185, True, 4),
    (9, "LOVE.", 213, True, 3),
    (10, "So What", 562, False, 4),
    (10, "Freddie Freeloader", 586, False, 0),  # never played on purpose
    (10, "Blue in Green", 337, False, 2),
    (11, "Blinding Lights", 200, False, 9),
    (11, "Save Your Tears", 215, False, 6),
    (11, "In Your Eyes", 237, False, 3),
]

# (username, country, subscription, registered_at, number_of_listens, favourite genre ids)
USERS = [
    ("aidos_k", "Kazakhstan", "premium", "2024-02-11", 36, [4, 4, 4, 2]),
    ("madina_s", "Kazakhstan", "free", "2024-06-03", 26, [3, 3, 6]),
    ("timur_b", "Kazakhstan", "free", "2025-01-19", 20, [4, 1]),
    ("alina_r", "Russia", "premium", "2024-09-30", 25, [2, 2, 3]),
    ("ivan_p", "Russia", "free", "2025-03-08", 12, [1]),
    ("john_d", "USA", "premium", "2023-11-15", 28, [5, 1, 4]),
    ("emily_w", "USA", "free", "2025-05-22", 18, [3, 6]),
    ("lukas_m", "Germany", "premium", "2024-12-01", 22, [2, 1]),
    ("yuki_t", "Japan", "free", "2025-07-14", 15, [3, 6, 2]),
    ("sofia_g", "France", "premium", "2025-02-27", 8, [2, 3]),
    ("new_listener", "Kazakhstan", "free", "2026-11-20", 0, []),  # registered, never listened
    ("test_account", "USA", "free", "2026-11-01", 3, [1]),        # removed in 03_dml.sql
]

START = datetime(2026, 9, 1)
DAYS = 89  # 1 Sep .. 28 Nov 2026


def sql_str(s: str) -> str:
    return "'" + s.replace("'", "''") + "'"


def tracks_of_genre(genre_id):
    result = []
    for track_id, (album_id, _t, _d, _e, weight) in enumerate(TRACKS, start=1):
        if ALBUMS[album_id - 1][1] == genre_id and weight > 0:
            result.append((track_id, weight))
    return result


def random_time():
    day = START + timedelta(days=random.randrange(DAYS))
    hour = random.choices(range(24), weights=[1] * 7 + [3] * 3 + [2] * 7 + [5] * 6 + [2])[0]
    return day.replace(hour=hour, minute=random.randrange(60), second=random.randrange(60))


def seconds_played(duration):
    r = random.random()
    if r < 0.70:
        return duration                                  # full play
    if r < 0.90:
        return int(duration * random.uniform(0.4, 0.9))  # partial play
    return random.randint(8, 29)                         # skip


listens = []
for user_id, (_n, _c, _s, _r, count, fav_genres) in enumerate(USERS, start=1):
    for _ in range(count):
        genre = random.choice(fav_genres)
        candidates = tracks_of_genre(genre)
        track_id = random.choices([c[0] for c in candidates], weights=[c[1] for c in candidates])[0]
        duration = TRACKS[track_id - 1][2]
        listens.append((random_time(), user_id, track_id, seconds_played(duration)))

# a few "noise" plays (1-3 seconds) that 03_dml.sql deletes as accidental clicks
for user_id in (2, 5, 9):
    t = random.randrange(1, len(TRACKS) + 1)
    if TRACKS[t - 1][4] == 0:
        t = 1
    listens.append((random_time(), user_id, t, random.randint(1, 3)))

listens.sort()

out = []
w = out.append
w("-- =====================================================================")
w("-- Music Streaming Database")
w("-- 02_data.sql : sample data (generated by tools/generate_data.py)")
w("-- Catalog = real releases (public info), users and listens = synthetic.")
w("-- Run after 01_schema.sql on an empty database: IDs start from 1.")
w("-- =====================================================================")
w("")
w("INSERT INTO genres (name) VALUES")
w(",\n".join(f"    ({sql_str(g)})" for g in GENRES) + ";")
w("")
w("INSERT INTO artists (name, country) VALUES")
w(",\n".join(f"    ({sql_str(n)}, {sql_str(c)})" for n, c in ARTISTS) + ";")
w("")
w("INSERT INTO albums (artist_id, genre_id, title, release_date) VALUES")
w(",\n".join(f"    ({a}, {g}, {sql_str(t)}, DATE {sql_str(d)})" for a, g, t, d in ALBUMS) + ";")
w("")
w("INSERT INTO tracks (album_id, title, duration_sec, is_explicit) VALUES")
w(",\n".join(
    f"    ({a:>2}, {sql_str(t)}, {d}, {'TRUE' if e else 'FALSE'})" for a, t, d, e, _w in TRACKS) + ";")
w("")
w("INSERT INTO users (username, country, subscription, registered_at) VALUES")
w(",\n".join(
    f"    ({sql_str(n)}, {sql_str(c)}, {sql_str(s)}, DATE {sql_str(r)})" for n, c, s, r, _k, _f in USERS) + ";")
w("")
w(f"-- {len(listens)} plays between 2026-09-01 and 2026-11-28")
w("INSERT INTO listens (user_id, track_id, listened_at, seconds_played) VALUES")
w(",\n".join(
    f"    ({u:>2}, {t:>2}, TIMESTAMP '{ts:%Y-%m-%d %H:%M:%S}', {s})" for ts, u, t, s in listens) + ";")

print("\n".join(out))
