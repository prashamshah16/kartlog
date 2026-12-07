-- Drivers - prasham aarush khushi aryan karthik:no sessions, for S5 left join
-- Tracks - indikarting and erdas speedway
-- Sessions - indikarting 2026-11-22 prasham aarush khushi aryan , eerdas speedway 2026-11-15 aarush prasham , indikarting 2026-10-25 prasham aarush aryan
--Laps - 5 laps for each session, 27141 , 36705 , 28454 , 26392 and so on , between 25000 and 36000
-- Expected: drivers 5, tracks 2, sessions 9, laps 45
INSERT INTO drivers (name) VALUES
('prasham'),
('aarush'),
('khushi'),
('aryan'),
('karthik');

INSERT INTO tracks (name) VALUES
('indikarting'),
('erdas speedway');

INSERT INTO sessions (driver_id, track_id, session_date) VALUES
(1, 1, '2026-11-22'),
(2, 1, '2026-11-22'),
(3, 1, '2026-11-22'),
(4, 1, '2026-11-22'),
(2, 2, '2026-11-15'),
(1, 2, '2026-11-15'),
(1, 1, '2026-10-25'),
(2, 1, '2026-10-25'),
(4, 1, '2026-10-25');

INSERT INTO laps (session_id, time_ms, lap_number) VALUES
(1, 27141, 1),
(1, 36705, 2),
(1, 28454, 3),
(1, 26392, 4),
(1, 30000, 5),
(2, 25000, 1),
(2, 28000, 2),
(2, 29000, 3),
(2, 31000, 4),
(2, 32000, 5),
(3, 26000, 1),
(3, 27000, 2),
(3, 28000, 3),
(3, 29000, 4),
(3, 30000, 5),
(4, 25000, 1),
(4, 26000, 2),
(4, 27000, 3),
(4, 28000, 4),
(4, 29000, 5),
(5, 30000, 1),
(5, 31000, 2),
(5, 32000, 3),
(5, 33000, 4),
(5, 34000, 5),
(6, 33410, 1),
(6, 32875, 2),
(6, 32290, 3),
(6, 32640, 4),
(6, 31980, 5),
(7, 31520, 1),
(7, 30210, 2),
(7, 29870, 3),
(7, 29540, 4),
(7, 29105, 5),
(8, 29800, 1),
(8, 28900, 2),
(8, 28450, 3),
(8, 28100, 4),
(8, 27950, 5),
(9, 30500, 1),
(9, 29600, 2),
(9, 29100, 3),
(9, 28700, 4),
(9, 28300, 5);