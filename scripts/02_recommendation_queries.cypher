
// ============================================================================
// 1. VALIDAÇÃO DO MODELO E CONTAGEM DE ENTIDADES
// ============================================================================
CALL db.schema.visualization();

MATCH (n)
RETURN labels(n)[0] AS Entidade, count(n) AS Total
ORDER BY Total DESC;

// ============================================================================
// 2. RECOMENDAÇÃO POR CO-OCORRÊNCIA EM PLAYLISTS (VISUALIZAÇÃO DE CAMINHO)
// ============================================================================
MATCH caminho = (u:User {id: 'usr_01'})-[:LIKED]->(m:Music)<-[:CONTAINS]-(p:Playlist)-[:CONTAINS]->(rec:Music)
WHERE NOT (u)-[:LIKED]->(rec)
RETURN caminho;

// ============================================================================
// 3. RECOMENDAÇÃO HÍBRIDA RANQUEADA (GÊNERO + ARTISTA + PLAYLIST)
// ============================================================================
MATCH (u:User {id: 'usr_01'})
OPTIONAL MATCH (u)-[:LIKED]->(:Music)-[:HAS_GENRE]->(g:Genre)<-[:HAS_GENRE]-(rec:Music)
WHERE NOT (u)-[:LIKED]->(rec)
WITH u, rec, count(DISTINCT g) * 3 AS score_genero

OPTIONAL MATCH (u)-[:FOLLOWS]->(a:Artist)-[:PERFORMED]->(rec)
WITH u, rec, score_genero, count(DISTINCT a) * 5 AS score_artista

OPTIONAL MATCH (u)-[:LIKED]->(:Music)<-[:CONTAINS]-(p:Playlist)-[:CONTAINS]->(rec)
WHERE NOT (u)-[:LIKED]->(rec)
WITH rec, (score_genero + score_artista + count(DISTINCT p) * 2) AS pontuacao_total
WHERE rec IS NOT NULL AND pontuacao_total > 0

MATCH (art:Artist)-[:PERFORMED]->(rec)-[:HAS_GENRE]->(gen:Genre)
RETURN rec.title AS Musica_Recomendada,
       art.name AS Artista,
       gen.name AS Genero,
       rec.popularity AS Popularidade,
       pontuacao_total AS Score_Relevancia
ORDER BY Score_Relevancia DESC, Popularidade DESC
LIMIT 5;

// ============================================================================
// 4. RECOMENDAÇÃO ESPECÍFICA DO GÊNERO GOSPEL (COM ESTILO DO ARTISTA)
// ============================================================================
MATCH (u:User {id: 'usr_01'})-[:LIKED]->(m:Music)-[:HAS_GENRE]->(g:Genre {name: 'Gospel'})
MATCH (m)<-[:CONTAINS]-(p:Playlist)-[:CONTAINS]->(rec:Music)-[:HAS_GENRE]->(g)
WHERE NOT (u)-[:LIKED]->(rec)
MATCH (art:Artist)-[:PERFORMED]->(rec)
RETURN DISTINCT rec.title AS Musica_Recomendada,
       art.name AS Artista,
       art.style AS Estilo_Gospel,
       p.name AS Playlist_Origem,
       rec.popularity AS Popularidade
ORDER BY rec.popularity DESC;

// ============================================================================
// 5. FILTRAGEM COLABORATIVA (USUÁRIOS COM GOSTO SEMELHANTE)
// ============================================================================
MATCH (u1:User {id: 'usr_01'})-[:LIKED]->(m:Music)<-[:LIKED]-(u2:User)
WHERE u1 <> u2
MATCH (u2)-[:LIKED]->(rec:Music)
WHERE NOT (u1)-[:LIKED]->(rec)
MATCH (art:Artist)-[:PERFORMED]->(rec)
RETURN rec.title AS Musica_Recomendada,
       art.name AS Artista,
       count(DISTINCT u2) AS Usuarios_Em_Comum
ORDER BY Usuarios_Em_Comum DESC, rec.popularity DESC
LIMIT 5;

// ============================================================================
// 6. ANÁLISE DE ENGAJAMENTO POR SESSÃO E DISPOSITIVO
// ============================================================================
MATCH (u:User)-[:STARTED]->(s:Session)-[l:LISTENED]->(m:Music)-[:HAS_GENRE]->(g:Genre)
RETURN s.device AS Dispositivo,
       g.name AS Genero,
       sum(l.play_count) AS Total_Reproducoes,
       round(avg(CASE WHEN l.completed THEN 1.0 ELSE 0.0 END) * 100, 1) AS Taxa_Conclusao_Pct
ORDER BY Total_Reproducoes DESC;
