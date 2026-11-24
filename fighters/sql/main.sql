CREATE TABLE st (
    id INTEGER PRIMARY KEY,
    dir INTEGER NOT NULL,
    steps INTEGER NOT NULL
);
INSERT INTO st (id, dir, steps) VALUES (1, abs(random()) % 8, 0);

CREATE TABLE inp (
    id INTEGER PRIMARY KEY,
    tick INTEGER, x INTEGER, y INTEGER, w INTEGER, h INTEGER,
    n INTEGER, e INTEGER, s INTEGER, wd INTEGER,
    seed INTEGER, energy INTEGER,
    ne INTEGER, se INTEGER, sw INTEGER, nw INTEGER
);
INSERT INTO inp VALUES (1, 0, 0, 0, 96, 64, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0);

CREATE VIEW next_move AS
WITH dirs(d, name, val) AS (
    SELECT 0, 'N',  n  FROM inp WHERE id = 1 UNION ALL
    SELECT 1, 'E',  e  FROM inp WHERE id = 1 UNION ALL
    SELECT 2, 'S',  s  FROM inp WHERE id = 1 UNION ALL
    SELECT 3, 'W',  wd FROM inp WHERE id = 1 UNION ALL
    SELECT 4, 'NE', ne FROM inp WHERE id = 1 UNION ALL
    SELECT 5, 'SE', se FROM inp WHERE id = 1 UNION ALL
    SELECT 6, 'SW', sw FROM inp WHERE id = 1 UNION ALL
    SELECT 7, 'NW', nw FROM inp WHERE id = 1
),
ranked AS (
    SELECT d, name, val,
        CASE val
            WHEN 2 THEN 30
            WHEN 0 THEN 20
            WHEN 1 THEN 5
            ELSE -100
        END + (abs(random()) % 22) AS score
    FROM dirs
    WHERE val != 3
    ORDER BY score DESC
    LIMIT 1
)
SELECT
    CASE
        WHEN (SELECT energy FROM inp WHERE id = 1) >= 10 AND (abs(random()) % 100) < 35 THEN 'SPECIAL'
        WHEN (SELECT energy FROM inp WHERE id = 1) >= 4 AND (abs(random()) % 100) < 40 THEN 'DASH ' || COALESCE((SELECT name FROM ranked), 'N')
        ELSE COALESCE((SELECT name FROM ranked), 'STAY')
    END AS move;
