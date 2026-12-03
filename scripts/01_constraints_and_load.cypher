
// ============================================================================
// 1. CONSTRAINTS E ÍNDICES DE UNICIDADE
// ============================================================================
CREATE CONSTRAINT user_id IF NOT EXISTS FOR (u:User) REQUIRE u.id IS UNIQUE;
CREATE CONSTRAINT music_id IF NOT EXISTS FOR (m:Music) REQUIRE m.id IS UNIQUE;
CREATE CONSTRAINT artist_id IF NOT EXISTS FOR (a:Artist) REQUIRE a.id IS UNIQUE;
CREATE CONSTRAINT album_id IF NOT EXISTS FOR (al:Album) REQUIRE al.id IS UNIQUE;
CREATE CONSTRAINT playlist_id IF NOT EXISTS FOR (p:Playlist) REQUIRE p.id IS UNIQUE;
CREATE CONSTRAINT session_id IF NOT EXISTS FOR (s:Session) REQUIRE s.id IS UNIQUE;
CREATE CONSTRAINT genre_name IF NOT EXISTS FOR (g:Genre) REQUIRE g.name IS UNIQUE;

// ============================================================================
// 2. INGESTÃO BASE VIA LOAD CSV (GITHUB RAW)
// ============================================================================

// 2.1 Genres
LOAD CSV WITH HEADERS FROM 'https://raw.githubusercontent.com/Jonconect/neo4j-music-recommendation-graph/main/data/genres.csv' AS row
MERGE (:Genre {name: row.name});

// 2.2 Artists
LOAD CSV WITH HEADERS FROM 'https://raw.githubusercontent.com/Jonconect/neo4j-music-recommendation-graph/main/data/artists.csv' AS row
MERGE (a:Artist {id: row.id})
SET a.name = row.name,
    a.type = row.type,
    a.followers = toInteger(row.followers),
    a.birth_date = CASE WHEN row.birth_date IS NOT NULL AND row.birth_date <> '' THEN date(row.birth_date) ELSE null END,
    a.country = row.country,
    a.debut_year = toInteger(row.debut_year);

// 2.3 Albums
LOAD CSV WITH HEADERS FROM 'https://raw.githubusercontent.com/Jonconect/neo4j-music-recommendation-graph/main/data/albums.csv' AS row
MERGE (al:Album {id: row.id})
SET al.name = row.name,
    al.release_year = toInteger(row.release_year)
WITH al, row
MATCH (a:Artist {id: row.artist_id})
MERGE (a)-[:RELEASED]->(al);

// 2.4 Musics
LOAD CSV WITH HEADERS FROM 'https://raw.githubusercontent.com/Jonconect/neo4j-music-recommendation-graph/main/data/musics.csv' AS row
MERGE (m:Music {id: row.id})
SET m.title = row.title,
    m.duration_ms = toInteger(row.duration_ms),
    m.popularity = toInteger(row.popularity)
WITH m, row
MATCH (a:Artist {id: row.artist_id})
MATCH (al:Album {id: row.album_id})
MATCH (g:Genre {name: row.genre})
MERGE (a)-[:PERFORMED {role: 'Main'}]->(m)
MERGE (m)-[:IN_ALBUM {track_number: toInteger(row.track_number)}]->(al)
MERGE (m)-[:HAS_GENRE]->(g);

// 2.5 Users
LOAD CSV WITH HEADERS FROM 'https://raw.githubusercontent.com/Jonconect/neo4j-music-recommendation-graph/main/data/users.csv' AS row
MERGE (u:User {id: row.id})
SET u.name = row.name,
    u.country = row.country,
    u.signup_date = date(row.signup_date);

// 2.6 Playlists
LOAD CSV WITH HEADERS FROM 'https://raw.githubusercontent.com/Jonconect/neo4j-music-recommendation-graph/main/data/playlists.csv' AS row
MERGE (p:Playlist {id: row.id})
SET p.name = row.name,
    p.created_at = date(row.created_at)
WITH p, row
MATCH (u:User {id: row.user_id})
MERGE (u)-[:CREATED]->(p);

// 2.7 Playlist Musics
LOAD CSV WITH HEADERS FROM 'https://raw.githubusercontent.com/Jonconect/neo4j-music-recommendation-graph/main/data/playlist_musics.csv' AS row
MATCH (p:Playlist {id: row.playlist_id})
MATCH (m:Music {id: row.music_id})
MERGE (p)-[c:CONTAINS]->(m)
SET c.added_at = date(row.added_at),
    c.order = toInteger(row.order);

// 2.8 Sessions
LOAD CSV WITH HEADERS FROM 'https://raw.githubusercontent.com/Jonconect/neo4j-music-recommendation-graph/main/data/sessions.csv' AS row
MERGE (s:Session {id: row.id})
SET s.start_time = datetime(row.start_time),
    s.device = row.device
WITH s, row
MATCH (u:User {id: row.user_id})
MERGE (u)-[:STARTED]->(s);

// 2.9 Interactions (LISTENED, LIKED, FOLLOWS)
LOAD CSV WITH HEADERS FROM 'https://raw.githubusercontent.com/Jonconect/neo4j-music-recommendation-graph/main/data/interactions.csv' AS row
FOREACH (_ IN CASE WHEN row.type = 'LISTENED' THEN [1] ELSE [] END |
  MERGE (s:Session {id: row.source_id})
  MERGE (m:Music {id: row.target_id})
  MERGE (s)-[l:LISTENED]->(m)
  SET l.play_count = toInteger(row.play_count),
      l.completed = toBoolean(row.completed),
      l.timestamp = datetime(row.timestamp)
)
FOREACH (_ IN CASE WHEN row.type = 'LIKED' THEN [1] ELSE [] END |
  MERGE (u:User {id: row.source_id})
  MERGE (m:Music {id: row.target_id})
  MERGE (u)-[lk:LIKED]->(m)
  SET lk.liked_at = datetime(row.timestamp)
)
FOREACH (_ IN CASE WHEN row.type = 'FOLLOWS' THEN [1] ELSE [] END |
  MERGE (u:User {id: row.source_id})
  MERGE (a:Artist {id: row.target_id})
  MERGE (u)-[f:FOLLOWS]->(a)
  SET f.since = datetime(row.timestamp)
);

// ============================================================================
// 3. EXPANSÃO DO CATÁLOGO: GÊNERO GOSPEL (10 ARTISTAS, ÁLBUNS E PLAYLISTS)
// ============================================================================
MERGE (g:Genre {name: 'Gospel'});

UNWIND [
  {id: 'art_16', name: 'Fernandinho', type: 'Solo', style: 'Pop Rock Congregacional', followers: 4800000, country: 'Brasil', debut_year: 2001},
  {id: 'art_17', name: 'Aline Barros', type: 'Solo', style: 'Pop Gospel / Adoração', followers: 6200000, country: 'Brasil', debut_year: 1995},
  {id: 'art_18', name: 'Gabriela Rocha', type: 'Solo', style: 'Worship Contemporâneo', followers: 7100000, country: 'Brasil', debut_year: 2007},
  {id: 'art_19', name: 'Morada', type: 'Banda', style: 'Indie Worship', followers: 3500000, country: 'Brasil', debut_year: 2009},
  {id: 'art_20', name: 'Diante do Trono', type: 'Banda', style: 'Adoração Congregacional', followers: 5400000, country: 'Brasil', debut_year: 1997},
  {id: 'art_21', name: 'Preto no Branco', type: 'Banda', style: 'Soul / Black Music Gospel', followers: 2900000, country: 'Brasil', debut_year: 2015},
  {id: 'art_22', name: '
