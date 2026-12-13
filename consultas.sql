# 1. A nova tabela é a dim_dia_festival e ajuda a saber se o dia da semana influência a quantidade de ingressos vendidos

# 2. Chave primária:
# dim_atracao -> atracao_id
# dim_dia_festival -> dia_festival_id
# fato_ingresso -> venda_id

# 3. Chaves estrangeiras da tabela fato:
# atracao_id -> dim_atracao -> atracao_id
# dia_festival_id -> dim_dia_festival -> dia_festival_id

# 4. Cardinalidade entre as tabelas:
# dim_atracao (1):(N) fato_ingresso
# dim_dia_festival (1):(N) fato_ingresso

# Pergunta de negócio: Qual dia da semana estão concentrada as maiores receitas?
# Métrica: fato_ingresso.valor
# Categoria da tebela nova: dim_dia_festival.dia_semana
# Decisão que o resultado apoiaria: Quais dias da semana priorizar o orçamento de 
# marketing e contratação de atrações principais para maximizar o faturamento?

# Consulta 1 - Banco e tabelas
USE db_festival_musica;
SHOW TABLES;

# Consulta 2 - Colunas e tipos de tabelas
DESCRIBE fato_ingresso;
DESCRIBE dim_atracao;
DESCRIBE dim_dia_festival;

# Consulta 3 - Linhas por tabela
SELECT 'dim_atracao' AS tabela, COUNT(*) AS linhas FROM dim_atracao
UNION ALL
SELECT 'dim_dia_festival', COUNT(*) FROM dim_dia_festival
UNION ALL
SELECT 'fato_ingresso', COUNT(*) FROM fato_ingresso;

# Consulta 4 - Chave primária única
SELECT COUNT(*) AS linhas, COUNT(DISTINCT venda_id) AS ids_distintos
FROM fato_ingresso;

# Consulta 5 - Chave estrangeira
SELECT
    SUM(CASE WHEN f.dia_festival_id IS NULL THEN 1 ELSE 0 END) AS fk_vazia,
    SUM(CASE WHEN f.dia_festival_id IS NOT NULL AND d.dia_festival_id IS NULL THEN 1 ELSE 0 END) AS fk_sem_cadastro
FROM fato_ingresso as f
LEFT JOIN dim_dia_festival as d ON f.dia_festival_id = d.dia_festival_id;

# Consulta 6 - Valores Ausentes
SELECT COUNT(*) AS total,
       COUNT(valor) AS preenchidos,
       COUNT(*) - COUNT(valor) AS ausentes
FROM fato_ingresso;

# Leitura da conferência
# Todas as chaves primárias são únicas, fato_ingresso -> 55000, dim_atracao -> 10100, dim_dia_festival -> 144
# As chaves estrangeiras batem com as dimensões
# Não há valores ausentes
# Não há valores ausentes

# Consulta 7 - Quantos registros da fato por item da dimensãoptimize
SELECT atracao_id, COUNT(*) AS registros
FROM fato_ingresso
GROUP BY atracao_id
ORDER BY registros DESC
LIMIT 5; 

SELECT dia_festival_id, COUNT(*) AS registros
FROM fato_ingresso
GROUP BY dia_festival_id
ORDER BY registros DESC
LIMIT 5; 

# Consulta 8 - Linhas antes e depois do INNER JOIN
SELECT
    (SELECT COUNT(*) FROM fato_ingresso) AS linhas_fato,
    (SELECT COUNT(*)
     FROM fato_ingresso f
     INNER JOIN dim_atracao d ON f.atracao_id = d.atracao_id) AS linhas_depois_do_join;

SELECT
    (SELECT COUNT(*) FROM fato_ingresso) AS linhas_fato,
    (SELECT COUNT(*)
     FROM fato_ingresso f
     INNER JOIN dim_dia_festival d ON f.dia_festival_id = d.dia_festival_id) AS linhas_depois_do_join;


# Leitura da cardinalidade
# Ligação com a dim_atracoes: Antes = 55000, Depois = 55000
# Ligação com a dim_atracoes: Antes = 55000, Depois = 55000
# Ambas as ligações são do tipo 1:N, como no desenho
# O resultado não contradisse o DER

# Consulta 9 - Métrica por categoria da tabela nova
SELECT n.dia_semana AS grupo,                
       COUNT(*) AS registros,
       ROUND(AVG(f.valor), 2) AS media,         
       ROUND(STDDEV_SAMP(f.valor), 2) AS desvio_padrao
FROM fato_ingresso f
INNER JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id     
GROUP BY n.dia_semana
ORDER BY media DESC;

# Insight da primeira consulta

# Quarta-Feira tem média de valor do ingresso igual a R$475,49, contra R$465,13 de Sábado. 
# Que a diferença é de apenas R$10,36, indicando que o ticket médio se mantem estável, o que pode indicar que 
# sábado tem um alto faturamento por conta da quantidade de ingressos vendidos, e não do preço mais alto.

# O desvio padrão de quarta-feira é R$465,63. A alta variação, mesmo com uma grande quantidade de registros, 
# está quase igual à média e, indica uma grande dispersão nos valores pagos, possivelmente por conta dos tipos dos ingressos.

# Decisão: Como o ticket médio se mantem estável, deve-se concentrar os investimentos nos dias de maior volume, 
# neste caso, Sábado e Domingo e, além disso, criar promoções para aumentar a ocupação nos dias de menor píblico.

# Consulta 10 - Itens da dimensão sem nenhum registro (LEFT JOIN)
SELECT d.dia_festival_id, COUNT(f.dia_festival_id) AS registros
FROM dim_dia_festival d
LEFT JOIN fato_ingresso f ON f.dia_festival_id = d.dia_festival_id
GROUP BY d.dia_festival_id
HAVING COUNT(f.dia_festival_id) = 0;

# Consulta 11 - A mesma perguta com RIGHT JOIN
SELECT d.dia_festival_id, COUNT(f.dia_festival_id) AS registros
FROM fato_ingresso f
RIGHT JOIN dim_dia_festival d ON f.dia_festival_id = d.dia_festival_id
GROUP BY d.dia_festival_id
HAVING COUNT(f.dia_festival_id) = 0;

# Consulta 12 - Múltiplos JOINs e HAVING
SELECT d.palco AS grupo_1,           
       n.dia_semana AS grupo_2,               
       COUNT(*) AS registros,
       ROUND(AVG(f.valor), 2) AS media,
       ROUND(STDDEV_SAMP(f.valor), 2) AS desvio_padrao
FROM fato_ingresso f
INNER JOIN dim_atracao d ON f.atracao_id = d.atracao_id
INNER JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id
GROUP BY d.palco, n.dia_semana
HAVING COUNT(*) >= 10                  
ORDER BY media DESC;

# Consulta 13 - Média e mediana por grupo
SELECT grupo,
       COUNT(*) AS registros,
       ROUND(AVG(x), 2) AS media,
       ROUND(AVG(CASE WHEN rn IN (FLOOR((qtd + 1) / 2), CEIL((qtd + 1) / 2)) THEN x END), 2) AS mediana
FROM (
    SELECT n.dia_semana AS grupo,
           f.valor AS x,
           ROW_NUMBER() OVER (PARTITION BY n.dia_semana ORDER BY f.valor) AS rn,
           COUNT(*) OVER (PARTITION BY n.dia_semana) AS qtd
    FROM fato_ingresso f
    INNER JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id
    WHERE f.valor IS NOT NULL
) AS t
GROUP BY grupo
ORDER BY media DESC;

# Consulta 14 - Subquery no WHERE
SELECT f.dia_festival_id, f.valor
FROM fato_ingresso f
WHERE f.valor > (SELECT AVG(valor) FROM fato_ingresso)
ORDER BY f.valor DESC
LIMIT 10;

# Consulta 15 - Subquery no FROM
SELECT g.grupo, g.registros, g.media
FROM (
    SELECT n.dia_semana AS grupo,
           COUNT(*) AS registros,
           ROUND(AVG(f.valor), 2) AS media
    FROM fato_ingresso f
    INNER JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id
    GROUP BY n.dia_semana
) AS g
WHERE g.media > (SELECT AVG(valor) FROM fato_ingresso)
ORDER BY g.media DESC;

# Leitura das consultas ampliadas
# Em ambas as colunas, há 0 linhas, mostrando que para cada dia da semana, há pelo menos uma venda na tabela fato
# Na consulta 12, o grupo com maior média é o palco acustico na sexta-feira (R$518,49), porém, na consulta 13,
# a mediana mais alta é na quarta-feira, confirmando assim a consulta 9 como sendo a maior no ranking.
# O grupo com maior desvio padrão é a do palco acustico na sexta-feira(R$ 506,82), com apenas 355 registros
# Eles mostram que há valores puxando a média para cima.

# Consulta 16 - Consulta de análise
SELECT f.venda_id,
       f.data_hora_venda,
       f.valor,
       f.tipo_ingresso,
       d.palco,
       n.dia_semana
FROM fato_ingresso f
LEFT JOIN dim_atracao d ON f.atracao_id = d.atracao_id
LEFT JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id;

# Consulta 17 - Conferir a Consulta 16
-- 17a) A consulta de análise tem as mesmas linhas da fato?
SELECT (SELECT COUNT(*) FROM fato_ingresso) AS linhas_fato,
       (SELECT COUNT(*)
        FROM fato_ingresso f
        LEFT JOIN dim_atracao d ON f.atracao_id = d.atracao_id
        LEFT JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id) AS linhas_analise;

-- 17b) A consulta de análise, agregada, devolve o mesmo que a Consulta 09?
SELECT a.dia_semana AS grupo,
       COUNT(*) AS registros,
       ROUND(AVG(a.valor), 2) AS media
FROM (
	   SELECT f.venda_id,
		   f.data_hora_venda,
		   f.valor,
		   f.tipo_ingresso,
		   d.palco,
		   n.dia_semana
	FROM fato_ingresso f
	LEFT JOIN dim_atracao d ON f.atracao_id = d.atracao_id
	LEFT JOIN dim_dia_festival n ON f.dia_festival_id = n.dia_festival_id
) AS a
GROUP BY a.dia_semana
ORDER BY media DESC;

# Consulta 19 - Medidas gerais no SQL
-- 19a) Contagem, média e desvio padrão amostral
SELECT COUNT(valor) AS preenchidos,
       ROUND(AVG(valor), 2) AS media,
       ROUND(STDDEV_SAMP(valor), 2) AS desvio_padrao
FROM fato_ingresso;

-- 19b) Mediana
SELECT ROUND(AVG(x), 2) AS mediana
FROM (
    SELECT valor AS x,
           ROW_NUMBER() OVER (ORDER BY valor) AS rn,
           COUNT(*) OVER () AS qtd
    FROM fato_ingresso
    WHERE valor IS NOT NULL
) AS t
WHERE rn IN (FLOOR((qtd + 1) / 2), CEIL((qtd + 1) / 2));

# Reconciliação com o Notebook do Desafio 02
# Medida comparada: média / mediana / desvio padrão
# Notebook (Desafio 02): 469,54 / 290,00 / 455,12
# SQL (Consulta 19): 469,54 / 290,01 / 455,12
# Bate? Sim, porém, na mediana há uma diferença de 0,01, que pode ser ocasionada pela forma como as 
# ferramentas fazem o calculo de maneiras diferentes.
