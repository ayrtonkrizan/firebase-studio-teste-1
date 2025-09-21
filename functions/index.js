
const functions = require('firebase-functions');
const admin = require('firebase-admin');
const { BigQuery } = require('@google-cloud/bigquery');
const { CsvToJsonTransformer } = require('./csv-parser');

admin.initializeApp();
const bigquery = new BigQuery();

const BUCKET_NAME = 'sysmass-d2a31.appspot.com';
const BIGQUERY_DATASET = 'sysmass';

// --- CONFIGURAÇÃO CENTRALIZADA DOS PROVEDORES ---
const PROVIDER_CONFIG = {
  'importacoes/pagbank/': {
    table: 'pagbank_stream',
    idField: 'Código da Transação',
  },
  'importacoes/stone/': {
    table: 'stone_stream',
    idField: 'STONE ID',
  },
  'importacoes/moderninha/': {
    table: 'moderninha_stream',
    idField: 'Transacao_ID',
  },
  'importacoes/pixmaq/': { // NOVA CONFIGURAÇÃO ADICIONADA
    table: 'pixmaq_stream',
    idField: 'Comprovante',
  },
};

/**
 * Função genérica para processar um arquivo CSV e inserir no BigQuery em lotes.
 * @param {object} object O objeto de evento do Cloud Storage.
 * @param {string} bigQueryTable A tabela de destino no BigQuery.
 * @param {string} idField O nome do campo no CSV a ser usado como 'id'.
 */
async function processCsvToBigQuery(object, bigQueryTable, idField) {
  const filePath = object.name;

  if (!filePath.toLowerCase().endsWith('.csv')) {
    return functions.logger.log(`Arquivo ${filePath} não é CSV. Ignorando.`);
  }

  functions.logger.log(`Iniciando processamento em lotes do CSV: ${filePath} para a tabela ${bigQueryTable}`);

  const file = admin.storage().bucket(object.bucket).file(filePath);
  const table = bigquery.dataset(BIGQUERY_DATASET).table(bigQueryTable);
  const csvParser = new CsvToJsonTransformer(idField);
  const fileStream = file.createReadStream();

  const BATCH_SIZE = 500;
  let rowsToInsert = [];

  return new Promise((resolve, reject) => {
    const pipeline = fileStream.pipe(csvParser);

    pipeline.on('data', async (row) => {
      rowsToInsert.push(row);
      if (rowsToInsert.length >= BATCH_SIZE) {
        // Pausa o stream de leitura para não consumir mais memória.
        fileStream.pause();
        const batch = [...rowsToInsert]; // Cria uma cópia do lote atual.
        rowsToInsert = []; // Limpa para o próximo lote.

        try {
          functions.logger.log(`Inserindo lote de ${batch.length} linhas em ${bigQueryTable}.`);
          await table.insert(batch);
          // Lote inserido com sucesso, pode continuar lendo o arquivo.
          fileStream.resume();
        } catch (err) {
          functions.logger.error('ERRO AO INSERIR LOTE NO BIGQUERY:', JSON.stringify(err.errors));
          fileStream.destroy(err); // Interrompe o processo em caso de erro.
          reject(err);
        }
      }
    });

    pipeline.on('finish', async () => {
      // O arquivo terminou de ser lido, insere o lote final restante.
      if (rowsToInsert.length > 0) {
        try {
          functions.logger.log(`Inserindo lote final de ${rowsToInsert.length} linhas em ${bigQueryTable}.`);
          await table.insert(rowsToInsert);
          functions.logger.log('Lote final inserido com sucesso!');
          resolve();
        } catch (err) {
          functions.logger.error('ERRO AO INSERIR LOTE FINAL NO BIGQUERY:', JSON.stringify(err.errors));
          reject(err);
        }
      } else {
        functions.logger.log('Processamento do CSV concluído. Nenhum lote final para inserir.');
        resolve();
      }
    });

    pipeline.on('error', (err) => {
      functions.logger.error('Erro no stream de processamento do CSV.', err);
      reject(err);
    });
  });
}

// --- FUNÇÃO ROTEADORA PRINCIPAL ---
exports.importCsvRouter = functions
  .runWith({ memory: '2GB', timeoutSeconds: 540 }) // Mantém os recursos máximos
  .storage.bucket(BUCKET_NAME)
  .object()
  .onFinalize(async (object) => {
    const filePath = object.name;
    const providerPath = Object.keys(PROVIDER_CONFIG).find(path => filePath.startsWith(path));

    if (providerPath) {
      const config = PROVIDER_CONFIG[providerPath];
      functions.logger.log(`Arquivo ${filePath} correspondeu ao provedor: ${providerPath}. Processando...`);
      await processCsvToBigQuery(object, config.table, config.idField);
    } else {
      functions.logger.log(`Arquivo ${filePath} não corresponde a nenhuma pasta de importação. Ignorando.`);
    }
  });
