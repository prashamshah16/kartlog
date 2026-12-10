-- best lap per driver per track
--output driver_name , track_name , best_lap_time_ms with 6 rows
select d.name as driver_name , t.name as track_name , MIN(l.time_ms) as best_lap_time_ms
from drivers d 
    inner join sessions s 
        on d.id = s.driver_id
    inner join tracks t 
        on s.track_id = t.id
    inner join laps l 
        on s.id = l.session_id
group by d.name , t.name
order by d.name , t.name;