-- Esta query transforma os dados brutos da tabela pixmaq_stream em uma tabela estruturada e limpa.

CREATE OR REPLACE TABLE `sysmass-d2a31.sysmass.pixmaq`
AS
-- T0 representa a nossa tabela de stream com os dados mais recentes para cada ID
WITH T0 AS (
  SELECT
    T_STREAM.id,
    T_STREAM.createDate,
    T_STREAM.json
  FROM
    `sysmass-d2a31.sysmass.pixmaq_stream` T_STREAM
  -- A subquery T1 encontra a data de criação mais recente para cada ID de transação
  INNER JOIN (
    SELECT
      id,
      MAX(createDate) AS createDate
    FROM
      `sysmass-d2a31.sysmass.pixmaq_stream`
    GROUP BY
      id
  ) T1
  ON T_STREAM.id = T1.id AND T_STREAM.createDate = T1.createDate
)
-- Agora, selecionamos os dados da tabela T0 (que já está deduplicada) e transformamos o JSON
SELECT
  -- O ID da transação (Comprovante) já é a chave primária da nossa tabela de stream.
  T0.id AS comprovante,

  -- Concatena Data e Hora e converte para um DATETIME.
  -- Assumindo formato de data 'dd/MM/yyyy' e hora 'HH:mm:ss'
  SAFE.PARSE_DATETIME(
    '%d/%m/%Y %H:%M:%S',
    CONCAT(
      JSON_EXTRACT_SCALAR(T0.json, '$.Data'),
      ' ',
      JSON_EXTRACT_SCALAR(T0.json, '$.Hora')
    )
  ) AS data_transacao,

  JSON_EXTRACT_SCALAR(T0.json, '$.Serial') AS serial,

  -- Converte valores monetários, trocando a vírgula por ponto.
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.Repasse'), ',', '.') AS NUMERIC) AS repasse,
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.Valor'), ',', '.') AS NUMERIC) AS valor,

  -- Incluímos o timestamp do processamento para rastreabilidade
  T0.createDate as data_processamento

FROM T0;
