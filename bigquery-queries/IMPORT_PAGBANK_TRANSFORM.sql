
CREATE OR REPLACE TABLE `sysmass-d2a31.sysmass.pagbank`
AS
-- T0 representa a nossa tabela de stream com os dados mais recentes para cada ID
WITH T0 AS (
  SELECT
    T_STREAM.id,
    T_STREAM.createDate,
    T_STREAM.json
  FROM
    `sysmass-d2a31.sysmass.pagbank_stream` T_STREAM
  -- A subquery T1 encontra a data de criação mais recente para cada ID de transação
  INNER JOIN (
    SELECT
      id,
      MAX(createDate) AS createDate
    FROM
      `sysmass-d2a31.sysmass.pagbank_stream`
    GROUP BY
      id
  ) T1
  ON T_STREAM.id = T1.id AND T_STREAM.createDate = T1.createDate
)
-- Agora, selecionamos os dados da tabela T0 (que já está deduplicada) e transformamos o JSON
SELECT
  -- O ID já está na tabela principal, não precisamos extrair do JSON
  T0.id AS codigo_transacao,

  -- Extrai cada campo do JSON e aplica a conversão de tipo apropriada
  JSON_EXTRACT_SCALAR(T0.json, '$.Nome Cliente') AS nome_cliente,
  JSON_EXTRACT_SCALAR(T0.json, '$.E-mail Cliente') AS email_cliente,
  
  -- Converte as datas usando a máscara de formato correta ('dd/mm/yyyy hh:mm')
  SAFE.PARSE_DATETIME('%d/%m/%Y %H:%M', JSON_EXTRACT_SCALAR(T0.json, '$.Data da Transação')) AS data_transacao,
  SAFE.PARSE_DATETIME('%d/%m/%Y %H:%M', JSON_EXTRACT_SCALAR(T0.json, '$.Data prevista de liberação')) AS data_prevista_liberacao,

  JSON_EXTRACT_SCALAR(T0.json, '$.Bandeira') AS bandeira,
  JSON_EXTRACT_SCALAR(T0.json, '$.Forma de Pagamento') AS forma_pagamento,
  SAFE_CAST(JSON_EXTRACT_SCALAR(T0.json, '$.Parcela') AS INT64) AS parcela,
  
  -- Converte valores monetários, trocando a vírgula por ponto para o cast funcionar
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.Valor Bruto'), ',', '.') AS NUMERIC) AS valor_bruto,
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.Valor Taxa'), ',', '.') AS NUMERIC) AS valor_taxa,
  SAFE_CAST(REPLACE(JSON_EXTRACT_SCALAR(T0.json, '$.Valor Líquido'), ',', '.') AS NUMERIC) AS valor_liquido,

  JSON_EXTRACT_SCALAR(T0.json, '$.Status') AS status,
  JSON_EXTRACT_SCALAR(T0.json, '$.Número do Cartão') AS numero_cartao,
  JSON_EXTRACT_SCALAR(T0.json, '$.Código NSU') AS codigo_nsu,
  JSON_EXTRACT_SCALAR(T0.json, '$.Código de Autorização') AS codigo_autorizacao,
  JSON_EXTRACT_SCALAR(T0.json, '$.Identificação da Maquininha') AS identificacao_maquininha,
  JSON_EXTRACT_SCALAR(T0.json, '$.Código da Venda') AS codigo_venda,
  JSON_EXTRACT_SCALAR(T0.json, '$.Código Referência') AS codigo_referencia,
  JSON_EXTRACT_SCALAR(T0.json, '$.Nome Comprador') AS nome_comprador,
  JSON_EXTRACT_SCALAR(T0.json, '$.E-mail Comprador') AS email_comprador,
  
  -- Correção final: Usa TO_JSON_STRING para converter JSON->STRING, depois REPLACE e JSON_EXTRACT_SCALAR
  JSON_EXTRACT_SCALAR(REPLACE(TO_JSON_STRING(T0.json), '(PIX)', 'PIX'), '$.Código TX ID PIX') AS codigo_tx_id_pix,

  -- Incluímos o timestamp do processamento para rastreabilidade
  T0.createDate as data_processamento

FROM T0;
