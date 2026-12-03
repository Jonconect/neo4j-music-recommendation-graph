# 🎵 Motor de Recomendação Musical com Neo4j (Graph Database)

![Neo4j](https://img.shields.io/badge/Neo4j-AuraDB_Free-008CC1?style=for-the-badge&logo=neo4j&logoColor=white)
![Cypher](https://img.shields.io/badge/Query-Cypher-4581C3?style=for-the-badge)
![Git](https://img.shields.io/badge/Git-VS_Code_Terminal-F05032?style=for-the-badge&logo=git&logoColor=white)
![Status](https://img.shields.io/badge/Status-Conclu%C3%ADdo-success?style=for-the-badge)

Projeto prático desenvolvido para o desafio de **Modelagem de Dados em Grafos** da **DIO (Digital Innovation One)**. A solução implementa um sistema de recomendação musical em tempo real utilizando **Neo4j AuraDB** e **Cypher**, explorando conexões comportamentais e semânticas entre usuários, sessões de reprodução, faixas, artistas, álbuns, playlists e gêneros musicais.

---

## 🎯 Contexto do Problema e Justificativa para Grafos

Plataformas de streaming musical lidam com milhões de interações diárias (reproduções, curtidas, seguidores e curadoria de playlists). Em bancos de dados relacionais tradicionais (SQL), responder a perguntas de recomendação em tempo real exige múltiplos `JOINs` custosos em tabelas associativas gigantescas, degradando a latência conforme a profundidade das conexões aumenta.

**Por que utilizar um Banco de Dados Orientado a Grafos (Neo4j)?**
- **Travessia em Tempo Constante (*Index-Free Adjacency*):** Cada nó armazena ponteiros físicos diretos para seus relacionamentos, permitindo navegar por 3 ou 4 saltos (ex.: `Usuário -> Curtiu -> Música <- Contida em <- Playlist -> Contém -> Nova Música`) em milissegundos.
- **Modelagem Natural e Evolução Ágil:** O esquema reflete diretamente o domínio do negócio e permite expandir o grafo (como a adição de novos gêneros, subestilos de artistas e playlists temáticas) sem quebrar tabelas existentes.
- **Explicabilidade das Recomendações:** O próprio caminho do grafo justifica *por que* uma faixa foi sugerida ao usuário (co-ocorrência em playlist, afinidade de artista ou filtragem colaborativa).

---

## 🛠️ Pipeline e Jornada de Desenvolvimento

Este projeto foi construído de ponta a ponta seguindo um fluxo real de Engenharia de Dados e Versionamento:

1. **Geração e Estruturação dos Datasets Base (Microsoft Copilot + CSV):**
   - Criação de 9 arquivos CSV normalizados (`users.csv`, `sessions.csv`, `musics.csv`, `artists.csv`, `albums.csv`, `playlists.csv`, `playlist_musics.csv`, `genres.csv` e `interactions.csv`) representando o ecossistema inicial da plataforma.
2. **Versionamento via Git no Terminal do VS Code:**
   - Inicialização do repositório local (`git init`), configuração da branch principal (`main`), vinculação remota com o GitHub (`git remote add origin`), stage e commits estruturados (`git add .`, `git commit`, `git push -u origin main`) para disponibilizar os datasets na nuvem e permitir a ingestão direta via URLs *Raw* do GitHub.
3. **Modelagem e Ingestão Automatizada em Cypher (`LOAD CSV`):**
   - Desenvolvimento de scripts Cypher idempotentes utilizando `CREATE CONSTRAINT` (garantindo integridade e unicidade de chaves) e comandos `LOAD CSV WITH HEADERS` combinados com `MERGE` e `FOREACH` para importar nós e relacionamentos diretamente do repositório GitHub para o **Neo4j AuraDB Free**.
4. **Expansão de Domínio (Catálogo Gospel & Subestilos):**
   - Enriquecimento do grafo via script Cypher (`UNWIND` + `MERGE`) adicionando o gênero **Gospel**, **10 artistas brasileiros** com suas respectivas vertentes musicais (`style`), **10 álbuns**, **10 faixas**, **2 playlists temáticas** (*Adoração & Worship Brasil* e *Gospel Soul, Pop & Rock*) e novas interações de usuários.

---

## 🧩 Arquitetura e Modelo do Grafo

O modelo foi projetado com **7 rótulos de nós (*Labels*)** e **10 tipos de relacionamentos (*Relationships*)**:

### Entidades (Nós) e Propriedades
| Rótulo (`Label`) | Descrição | Propriedades Principais |
| :--- | :--- | :--- |
| **`User`** | Usuários da plataforma de streaming | `id`, `name`, `country`, `signup_date` |
| **`Session`** | Sessões individuais de reprodução | `id`, `start_time`, `device` |
| **`Music`** | Faixas musicais do catálogo | `id`, `title`, `duration_ms`, `popularity` |
| **`Artist`** | Artistas solo ou bandas | `id`, `name`, `type`, `style`, `followers`, `country`, `debut_year` |
| **`Album`** | Álbuns musicais lançados | `id`, `name`, `release_year` |
| **`Playlist`** | Listas de reprodução criadas por usuários | `id`, `name`, `created_at` |
| **`Genre`** | Gêneros musicais | `name` |

### Topologia de Relacionamentos
- `(:User)-[:STARTED]->(:Session)`
- `(:Session)-[:LISTENED {play_count, completed, timestamp}]->(:Music)`
- `(:User)-[:LIKED {liked_at}]->(:Music)`
- `(:User)-[:FOLLOWS {since}]->(:Artist)`
- `(:User)-[:CREATED]->(:Playlist)`
- `(:Playlist)-[:CONTAINS {added_at, order}]->(:Music)`
- `(:Artist)-[:PERFORMED {role}]->(:Music)`
- `(:Artist)-[:RELEASED]->(:Album)`
- `(:Music)-[:IN_ALBUM {track_number}]->(:Album)`
- `(:Music)-[:HAS_GENRE]->(:Genre)`

### Esquema Visual Gerado no Neo4j (`CALL db.schema.visualization()`)
![Schema do Grafo no Neo4j](images/schema_neo4j.png)

---

## 🔍 Perguntas de Negócio e Evidências Visuais

O motor de recomendação foi validado através de consultas Cypher escritas no arquivo [`scripts/02_recommendation_queries.cypher`](scripts/02_recommendation_queries.cypher), respondendo às seguintes perguntas de negócio:

1. **Co-ocorrência em Playlists:** *"Quais músicas estão presentes nas mesmas playlists das faixas que o usuário já curtiu, mas que ele ainda não ouviu/curtiu?"*
2. **Recomendação Híbrida Ranqueada:** *"Como combinar afinidade de gênero (peso 3), artistas seguidos (peso 5) e co-ocorrência em playlists (peso 2) para gerar um Top 5 personalizado?"*
3. **Filtragem Colaborativa:** *"Quais faixas foram curtidas por outros usuários que compartilham o mesmo gosto musical que o usuário alvo?"*
4. **Descoberta por Nicho e Subestilo (Gospel):** *"Quais faixas do gênero Gospel recomendar para a usuária `usr_01` detalhando a vertente musical de cada artista (Worship Contemporâneo, Pop Rock Congregacional, Soul/Black Music, Indie Worship)?"*
5. **Engajamento por Dispositivo e Gênero:** *"Qual é o volume total de reproduções e a taxa média de conclusão (`completed`) por dispositivo (`Mobile`, `Desktop`, `Smart TV`)?"*

### Evidência 1: Grafo de Recomendação por Co-ocorrência (`usr_01` — Ana Silva)
A consulta identifica que **Ana Silva** curtiu *Tempo Perdido* e *Camarote*, atravessa as playlists ponte (*Clássicos do Rock Brasileiro* e *Sertanejo Hits*) e recomenda novas faixas (*Pais e Filhos*, *Garota Nacional*, *Zóio de Lula*, *Pode Chorar* e *Infiel*):

![Evidência de Recomendação](images/evidencias_queries.png)

### Evidência 2: Expansão do Catálogo — Subgrafo do Gênero Gospel
Visualização da sub-rede Gospel conectando os usuários (**Ana Silva** e **Bruno Costa**), as playlists temáticas (*Adoração & Worship Brasil* e *Gospel Soul, Pop & Rock*), os 10 artistas gospel, seus álbuns e todas as faixas convergindo no nó central **`Gospel`**:

![Subgrafo Gospel no Neo4j](images/visualisation.png)

---

## 🩹 Troubleshooting e Lições Aprendidas

Durante a construção e integração entre o ambiente local, GitHub e Neo4j AuraDB, alguns desafios técnicos surgiram e foram solucionados:

1. **Erro de URL ao executar `LOAD CSV` no AuraDB:**
   - *Problema:* Ao passar o link comum da página web do GitHub (`github.com/.../blob/main/...`), o Neo4j retorna erro de parsing pois recebe uma página HTML em vez do texto puro.
   - *Solução:* Substituição das URLs pelos endpoints diretos de conteúdo bruto (`https://raw.githubusercontent.com/Jonconect/neo4j-music-recommendation-graph/main/data/...`), garantindo leitura limpa dos cabeçalhos CSV.
2. **Tipagem Explícita e Tratamento de Datas Nulas:**
   - *Problema:* O comando `LOAD CSV` lê todas as colunas originalmente como `String`, o que impede ordenações numéricas corretas e gera falha na função `date()` quando campos opcionais (como `birth_date` de bandas) vêm vazios.
   - *Solução:* Aplicação de conversões explícitas (`toInteger()`, `toBoolean()`, `datetime()`) e uso de estrutura condicional `CASE WHEN row.birth_date IS NOT NULL AND row.birth_date <> '' THEN date(row.birth_date) ELSE null END`.
3. **Idempotência na Carga de Dados:**
   - *Problema:* Reexecutar scripts de carga durante testes com `CREATE` duplicaria nós e relacionamentos.
   - *Solução:* Uso sistemático de `CREATE CONSTRAINT ... IF NOT EXISTS` aliado ao comando `MERGE` + `SET`, permitindo rodar o script `01_constraints_and_load.cypher` múltiplas vezes sem duplicar registros.

---

## 📁 Estrutura do Repositório

```text
neo4j-music-recommendation-graph/
├── data/                                # Datasets CSV estruturados para ingestão
│   ├── albums.csv
│   ├── artists.csv
│   ├── genres.csv
│   ├── interactions.csv
│   ├── musics.csv
│   ├── playlist_musics.csv
│   ├── playlists.csv
│   ├── sessions.csv
│   └── users.csv
├── images/                              # Evidências visuais do schema e das consultas
│   ├── schema_neo4j.png
│   ├── evidencias_queries.png
│   └── visualisation.png
├── scripts/                             # Scripts Cypher reprodutíveis e comentados
│   ├── 01_constraints_and_load.cypher
│   └── 02_recommendation_queries.cypher
└── README.md
