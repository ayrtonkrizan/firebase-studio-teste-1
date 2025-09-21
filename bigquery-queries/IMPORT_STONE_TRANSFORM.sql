-- Esta query transforma os dados brutos da tabela stone_stream em uma tabela estruturada e limpa.

CREATE OR REPLACE TABLE `sysmass-d2a31.sysmass.stone`
AS
-- T0 representa a nossa tabela de stream com os dados mais recentes para cada ID
WITH T0 AS (
  SELECT
    T_STREAM.id,
    T_STREAM.createDate,
    T_STREAM.json
  FROM
    `sysmass-d2a31.sysmass.stone_stream` T_STREAM
  -- A subquery T1 encontra a data de criação mais recente para cada ID de transação
  INNER JOIN (
    SELECT
      id,
      MAX(createDate) AS createDate
    FROM
      `sysmass-d2a31.sysmass.stone_stream`
    GROUP BY
      id
  ) T1
  ON T_STREAM.id = T1.id AND T_STREAM.createDate = T1.createDate
)
-- Agora, selecionamos os dados da tabela T0 (que já está deduplicada) e transformamos o JSON
SELECT
  -- O ID da transação (STONE ID) já é a chave primária da nossa tabela de stream.
  T0.id AS stone_id,

  -- Extrai os campos do JSON. Os nomes com espaços precisam de aspas simples no JSON_EXTRACT_SCALAR.
  JSON_EXTRACT_SCALAR(T0.json, '$.DOCUMENTO') AS documento,
  JSON_EXTRACT_SCALAR(T0.json, '$.STONECODE') AS stonecode,

  -- Converte as datas. Assumindo o formato 'dd/MM/yyyy'. Se for diferente, precisaremos ajustar.
  SAFE.PARSE_DATETIME('%d/%m/%Y %H:%M', JSON_EXTRACT_SCALAR(T0.json, '$.DATA DA VENDA')) AS data_venda,
  SAFE.PARSE_DATETIME('%d/%m/%Y %H:%M', JSON_EXTRACT_SCALAR(T0.json, '$.DATA DO ULTIMO STATUS')) AS data_ultimo_status,

  JSON_EXTRACT_SCALAR(T0.json, '$.BANDEIRA') AS bandeira,
  JSON_EXTRACT_SCALAR(T0.json, '$.PRODUTO') AS produto,
  SAFE_CAST(JSON_EXTRACT_SCALAR(T0.json, '$.N DE PARCELAS') AS INT64) AS n_parcelas,

  -- Converte valores monetários, trocando a vírgula por ponto.
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.VALOR BRUTO'), ',', '.') AS NUMERIC) AS valor_bruto,
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.VALOR LIQUIDO'), ',', '.') AS NUMERIC) AS valor_liquido,
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.DESCONTO DE MDR'), ',', '.') AS NUMERIC) AS desconto_mdr,
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.DESCONTO DE ANTECIPACAO'), ',', '.') AS NUMERIC) AS desconto_antecipacao,

  JSON_EXTRACT_SCALAR(T0.json, '$.N DO CARTAO') AS n_cartao,
  JSON_EXTRACT_SCALAR(T0.json, '$.MEIO DE CAPTURA') AS meio_captura,
  JSON_EXTRACT_SCALAR(T0.json, '$.N DE SERIE') AS n_serie,
  JSON_EXTRACT_SCALAR(T0.json, '$.ULTIMO STATUS') AS ultimo_status,

  -- Incluímos o timestamp do processamento para rastreabilidade
  T0.createDate as data_processamento

FROM T0;
