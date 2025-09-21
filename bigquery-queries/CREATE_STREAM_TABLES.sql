-- Este script cria as tabelas de 'stream', que são a área de preparação inicial para os dados brutos dos CSVs.
-- A estrutura é a mesma para todas as fontes, facilitando o processamento inicial.

-- Tabela para receber os dados brutos do PagBank
CREATE TABLE IF NOT EXISTS `sysmass-d2a31.sysmass.pagbank_stream` (
  id STRING OPTIONS(description="Identificador único da transação, extraído do campo 'Código da Transação' do CSV."),
  createDate TIMESTAMP OPTIONS(description="Timestamp de quando o registro foi processado e inserido pela Cloud Function."),
  json STRING OPTIONS(description="A linha original do CSV, convertida para um objeto JSON completo em formato de string.")
);

-- Tabela para receber os dados brutos da Stone
CREATE TABLE IF NOT EXISTS `sysmass-d2a31.sysmass.stone_stream` (
  id STRING OPTIONS(description="Identificador único da transação, extraído do campo 'STONE ID' do CSV."),
  createDate TIMESTAMP OPTIONS(description="Timestamp de quando o registro foi processado e inserido pela Cloud Function."),
  json STRING OPTIONS(description="A linha original do CSV, convertida para um objeto JSON completo em formato de string.")
);

-- Tabela para receber os dados brutos da Moderninha
CREATE TABLE IF NOT EXISTS `sysmass-d2a31.sysmass.moderninha_stream` (
  id STRING OPTIONS(description="Identificador único da transação, extraído do campo 'Transacao_ID' do CSV."),
  createDate TIMESTAMP OPTIONS(description="Timestamp de quando o registro foi processado e inserido pela Cloud Function."),
  json STRING OPTIONS(description="A linha original do CSV, convertida para um objeto JSON completo em formato de string.")
);

-- Tabela para receber os dados brutos do PixMaq (NOVO)
CREATE TABLE IF NOT EXISTS `sysmass-d2a31.sysmass.pixmaq_stream` (
  id STRING OPTIONS(description="Identificador único da transação, extraído do campo 'Comprovante' do CSV."),
  createDate TIMESTAMP OPTIONS(description="Timestamp de quando o registro foi processado e inserido pela Cloud Function."),
  json STRING OPTIONS(description="A linha original do CSV, convertida para um objeto JSON completo em formato de string.")
);
