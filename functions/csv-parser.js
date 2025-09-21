
const { Transform } = require('stream');
const functions = require('firebase-functions');

/**
 * A Transform stream that converts CSV data into JSON objects where the ID field
 * can be dynamically specified.
 */
class CsvToJsonTransformer extends Transform {
  // 1. Aceita um 'idField' no construtor para saber qual campo usar como ID.
  constructor(idField, options) {
    super({ ...options, objectMode: true });
    this.headers = null;
    this.previousChunk = '';
    this.separator = ';';
    this.quoteChar = '"';
    // 2. Armazena o campo de ID. Se nenhum for fornecido, usa o padrão antigo para manter a compatibilidade.
    this.idField = idField || 'Código da Transação'; 

    this.parserRegex = new RegExp(`\\s*(${this.quoteChar})?(.*?)\\1\\s*(?:${this.separator}|$)`, 'g');
    functions.logger.log(`CsvToJsonTransformer inicializado para usar o campo "${this.idField}" como ID.`);
  }

  _parseLine(line) {
    const matches = [...line.matchAll(this.parserRegex)];
    const values = matches.map(m => m[2]);
    if (values.length > 0 && values[values.length - 1] === '' && !line.endsWith(this.separator)) {
        values.pop();
    }
    return values;
  }

  _transform(chunk, encoding, callback) {
    const data = this.previousChunk + chunk.toString('utf-8');
    const lines = data.split(/\r?\n/);
    this.previousChunk = lines.pop() || '';

    if (!this.headers) {
      if (lines.length > 0) {
        this.headers = this._parseLine(lines.shift()).map(h => h.trim());
      } else {
        this.previousChunk += data;
        return callback();
      }
    }

    for (const line of lines) {
      if (line) {
        const values = this._parseLine(line);
        const jsonObject = {};
        this.headers.forEach((header, index) => {
          jsonObject[header] = values[index] !== undefined ? values[index] : null;
        });

        try {
          // 3. Usa o idField dinâmico para obter o ID da transação.
          const transactionId = jsonObject[this.idField];

          if (transactionId === undefined || transactionId === null || transactionId === '') {
            functions.logger.warn(`Linha ignorada por não conter um valor no campo de ID esperado: '${this.idField}'`, { originalLine: line });
          } else {
            const row = {
              // 4. O ID agora é mantido como string, o que é mais robusto.
              id: transactionId,
              createDate: new Date(),
              json: JSON.stringify(jsonObject),
            };
            this.push(row);
          }
        } catch (e) {
          functions.logger.error(`Erro ao processar a linha: ${JSON.stringify(jsonObject)}`, e);
        }
      }
    }

    callback();
  }

  _flush(callback) {
    // Lógica semelhante para qualquer dado remanescente no buffer.
    if (this.previousChunk && this.headers) {
      const line = this.previousChunk;
      this.previousChunk = '';
      if (line) {
        const values = this._parseLine(line);
        const jsonObject = {};
        this.headers.forEach((header, index) => {
          jsonObject[header] = values[index] !== undefined ? values[index] : null;
        });

        try {
          const transactionId = jsonObject[this.idField];
          if (transactionId !== undefined && transactionId !== null && transactionId !== '') {
            const row = {
              id: transactionId,
              createDate: new Date(),
              json: JSON.stringify(jsonObject),
            };
            this.push(row);
          }
        } catch (e) {
          functions.logger.error(`Erro ao processar linha final: ${JSON.stringify(jsonObject)}`, e);
        }
      }
    }
    callback();
  }
}

module.exports = { CsvToJsonTransformer };
