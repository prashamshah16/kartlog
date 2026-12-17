ALTER TABLE drivers
ADD email TEXT UNIQUE ,ADD password_hash TEXT ,ADD role TEXT NOT NULL DEFAULT 'driver' 
;
