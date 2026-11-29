# Music Streaming Database (PostgreSQL)

Final project for the University SQL course.

A relational database of a music streaming service. It stores artists, albums, tracks,
users and their listening history, and uses SQL to analyse which music is popular,
who listens to what, and how premium and free users behave.

**Goal:** demonstrate PostgreSQL features on a music catalog: database design with keys and
constraints, data changes, joins, grouping, subqueries, set operations and window functions.

## Repository structure

```
music-streaming-db/
├── README.md
├── sql/
│   ├── 00_run_all.sql     # runs all scripts in the correct order
│   ├── 01_schema.sql      # CREATE TABLE, constraints, indexes
│   ├── 02_data.sql        # INSERT sample data
│   ├── 03_dml.sql         # INSERT / UPDATE / DELETE examples
│   └── 04_queries.sql     # 21 analytical queries + 1 view
├── results/
│   └── query_results.txt  # output of all queries
└── tools/
    └── generate_data.py   # script that generated 02_data.sql
```

## Database schema

```mermaid
erDiagram
    ARTISTS ||--o{ ALBUMS  : releases
    GENRES  ||--o{ ALBUMS  : classifies
    ALBUMS  ||--|{ TRACKS  : contains
    USERS   ||--o{ LISTENS : makes
    TRACKS  ||--o{ LISTENS : "is played in"

    GENRES {
        int genre_id PK
        varchar name UK
    }
    ARTISTS {
        int artist_id PK
        varchar name UK
        varchar country
    }
    ALBUMS {
        int album_id PK
        int artist_id FK
        int genre_id FK
        varchar title
        date release_date
    }
    TRACKS {
        int track_id PK
        int album_id FK
        varchar title
        int duration_sec
        boolean is_explicit
    }
    USERS {
        int user_id PK
        varchar username UK
        varchar country
        varchar subscription
        date registered_at
    }
    LISTENS {
        int listen_id PK
        int user_id FK
        int track_id FK
        timestamp listened_at
        int seconds_played
    }
```

| Table     | Rows | Description |
|-----------|-----:|-------------|
| `genres`  | 6    | Music genres |
| `artists` | 7    | Bands and solo artists |
| `albums`  | 12   | Albums; each belongs to one artist and one genre |
| `tracks`  | 29   | Songs; each belongs to one album |
| `users`   | 11   | Listeners with `free` or `premium` subscription |
| `listens` | 212  | Listening history: one row = one play |

Row counts are after running `03_dml.sql`.

**Relationships**
- `artists` 1 : N `albums`, `albums` 1 : N `tracks`, `genres` 1 : N `albums`
- `users` N : M `tracks` through `listens` (a user plays many tracks, a track is played by many users)

**Constraints:** primary keys, foreign keys (`ON DELETE CASCADE` for dependent data),
`UNIQUE` names, `CHECK (duration_sec > 0)`, `CHECK (subscription IN ('free','premium'))`,
`CHECK (seconds_played >= 0)`. Indexes on `listens(user_id)`, `listens(track_id)`, `listens(listened_at)`.

## How to run

Requirements: PostgreSQL 14 or newer (tested on PostgreSQL 16).

```bash
git clone https://github.com/<your-username>/music-streaming-db.git
cd music-streaming-db

# create the database
psql -U postgres -c "CREATE DATABASE music_streaming;"

# run everything (schema -> data -> changes -> queries)
psql -U postgres -d music_streaming -f sql/00_run_all.sql
```

You can also run the files one by one (`01` → `02` → `03` → `04`) in VS Code with a PostgreSQL
extension, or in pgAdmin. The scripts can be re-run: `01_schema.sql` drops and recreates all tables.

## Main queries

| #   | Question | SQL concepts |
|-----|----------|--------------|
| Q1  | Tracks longer than 5 minutes | `WHERE`, `ORDER BY`, string functions |
| Q2  | Listener countries | `DISTINCT` |
| Q3  | Service overview (plays, hours, users) | `COUNT`, `SUM`, `AVG`, `MIN`, `MAX` |
| Q4  | Top-10 most played tracks | 4-table `JOIN`, `GROUP BY`, `LIMIT` |
| Q5  | Artists by listening time | `JOIN`, `GROUP BY`, `COUNT(DISTINCT)` |
| Q6  | Genres with at least 30 plays | `HAVING` |
| Q7  | Tracks that were never played | `LEFT JOIN ... IS NULL` |
| Q8  | Activity segment of every user | `LEFT JOIN`, `CASE` |
| Q9  | Tracks played more than average | subquery in `HAVING` |
| Q10 | Users who listened to Queen | subquery with `IN` |
| Q11 | Longest track on every album | correlated subquery |
| Q12 | Skip rate by artist | `CASE` inside `SUM` |
| Q13 | Plays by time of day | `CASE`, `EXTRACT` |
| —   | `listen_details` view | `CREATE VIEW` |
| Q14 | All countries in the service | `UNION` |
| Q15 | Users who like Electronic and Pop | `INTERSECT` |
| Q16 | Users who like Pop but not Hip-Hop | `EXCEPT` |
| Q17 | Track chart | `ROW_NUMBER`, `RANK`, `DENSE_RANK` |
| Q18 | Top-2 tracks in every genre | `PARTITION BY`, CTE |
| Q19 | Favourite artist of every user | `RANK` with `PARTITION BY` |
| Q20 | Weekly plays, running total, change | `SUM() OVER`, `LAG` |
| Q21 | Premium vs free users | `LEFT JOIN`, `CASE`, `NULLIF` |

Full output: [`results/query_results.txt`](results/query_results.txt).

## Key findings

- 212 plays and about 13.3 hours of music from September to November 2026; 10 of 11 users are active.
- The most played track is *Someone Like You* (18 plays), followed by *Bohemian Rhapsody* and *Get Lucky* (17 each).
- Daft Punk and Queen have almost the same number of plays (49 and 48), but Daft Punk has more
  listening hours (3.49 vs 2.58) because their tracks are longer.
- Evening (18:00–23:59) is the peak time: 85 of 212 plays (40%).
- Premium users play almost twice as much as free users (24.3 vs 13.2 plays per user) and skip less (12.3% vs 15.2%).
- 3 tracks were never played, two of them from the jazz album *Kind of Blue*: a case for better recommendations.

## Data sources and credits

- Artist names, album titles, track titles and release dates are public information about real
  releases (for example, Wikipedia and Discogs). Track durations are approximate album versions.
- Users and listening history are **synthetic** (not real people). They were generated by
  `tools/generate_data.py` with a fixed random seed, so results are the same on every run.
- The SQL scripts were drafted with the help of an AI assistant (Claude by Anthropic), then run,
  reviewed and modified by the author, as allowed by the course AI policy.

## Author

Shyryn Seitzhan, 230101069, SDU University, 2026

Faiz i Rusya tut toje byli)))
