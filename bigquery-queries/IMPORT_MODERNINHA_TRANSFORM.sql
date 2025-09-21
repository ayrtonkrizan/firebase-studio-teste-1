-- Esta query transforma os dados brutos da tabela moderninha_stream em uma tabela estruturada e limpa.

CREATE OR REPLACE TABLE `sysmass-d2a31.sysmass.moderninha`
AS
-- T0 representa a nossa tabela de stream com os dados mais recentes para cada ID
WITH T0 AS (
  SELECT
    T_STREAM.id,
    T_STREAM.createDate,
    T_STREAM.json
  FROM
    `sysmass-d2a31.sysmass.moderninha_stream` T_STREAM
  -- A subquery T1 encontra a data de criação mais recente para cada ID de transação
  INNER JOIN (
    SELECT
      id,
      MAX(createDate) AS createDate
    FROM
      `sysmass-d2a31.sysmass.moderninha_stream`
    GROUP BY
      id
  ) T1
  ON T_STREAM.id = T1.id AND T_STREAM.createDate = T1.createDate
)
-- Agora, selecionamos os dados da tabela T0 (que já está deduplicada) e transformamos o JSON
SELECT
  -- O ID da transação já é a chave primária da nossa tabela de stream.
  T0.id AS transacao_id,

  -- Extrai os campos do JSON. SAFE.PARSE_DATETIME e SAFE_CAST são usados para evitar erros.
  JSON_EXTRACT_SCALAR(T0.json, '$.Cliente_Nome') AS cliente_nome,
  JSON_EXTRACT_SCALAR(T0.json, '$.Cliente_Email') AS cliente_email,
  JSON_EXTRACT_SCALAR(T0.json, '$.Debito_Credito') AS debito_credito,
  JSON_EXTRACT_SCALAR(T0.json, '$.Tipo_Transacao') AS tipo_transacao,
  JSON_EXTRACT_SCALAR(T0.json, '$.Status') AS status,
  JSON_EXTRACT_SCALAR(T0.json, '$.Tipo_Pagamento') AS tipo_pagamento,

  -- Converte valores monetários, trocando a vírgula por ponto.
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.Valor_Bruto'), ',', '.') AS NUMERIC) AS valor_bruto,
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.Valor_Desconto'), ',', '.') AS NUMERIC) AS valor_desconto,
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.Valor_Taxa'), ',', '.') AS NUMERIC) AS valor_taxa,
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.Valor_Liquido'), ',', '.') AS NUMERIC) AS valor_liquido,

  JSON_EXTRACT_SCALAR(T0.json, '$.Transportadora') AS transportadora,
  JSON_EXTRACT_SCALAR(T0.json, '$.Num_Envio') AS num_envio,

  -- Converte as datas. Assumindo o formato 'dd/MM/yyyy HH:mm:ss'. Se for diferente, precisaremos ajustar a máscara.
  SAFE.PARSE_DATETIME('%d/%m/%Y %H:%M:%S', JSON_EXTRACT_SCALAR(T0.json, '$.Data_Transacao')) AS data_transacao,
  SAFE.PARSE_DATETIME('%d/%m/%Y %H:%M:%S', JSON_EXTRACT_SCALAR(T0.json, '$.Data_Compensacao')) AS data_compensacao,

  JSON_EXTRACT_SCALAR(T0.json, '$.Ref_Transacao') AS ref_transacao,
  SAFE_CAST(JSON_EXTRACT_SCALAR(T0.json, '$.Parcelas') AS INT64) AS parcelas,
  JSON_EXTRACT_SCALAR(T0.json, '$.Codigo_Usuario') AS codigo_usuario,
  JSON_EXTRACT_SCALAR(T0.json, '$.Codigo_Venda') AS codigo_venda,
  JSON_EXTRACT_SCALAR(T0.json, '$.Serial_Leitor') AS serial_leitor,
  JSON_EXTRACT_SCALAR(T0.json, '$.Recebimentos') AS recebimentos,
  JSON_EXTRACT_SCALAR(T0.json, '$.Recebidos') AS recebidos,

  -- Mais conversões de valores monetários.
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.Valor_Recebido'), ',', '.') AS NUMERIC) AS valor_recebido,
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.Valor_Tarifa_Intermediacao'), ',', '.') AS NUMERIC) AS valor_tarifa_intermediacao,
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.Valor_Taxa_Intermediacao'), ',', '.') AS NUMERIC) AS valor_taxa_intermediacao,
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.Valor_Taxa_Parcelamento'), ',', '.') AS NUMERIC) AS valor_taxa_parcelamento,
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.Valor_Tarifa_Boleto'), ',', '.') AS NUMERIC) AS valor_tarifa_boleto,

  JSON_EXTRACT_SCALAR(T0.json, '$.Bandeira_Cartao_Credito') AS bandeira_cartao_credito,

  -- Incluímos o timestamp do processamento para rastreabilidade
  T0.createDate as data_processamento

FROM T0;
