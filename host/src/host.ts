import {SingleConnectionRuntime} from '@malloydata/malloy';
import {readFile} from 'node:fs/promises';
import {pathToFileURL, fileURLToPath} from 'node:url';
import {DuckDBConnection} from '@malloydata/db-duckdb';

export interface Request {
  id: number | string;
  op: 'init' | 'compile';
  setup?: string[]; // init: DDL that creates stub tables so models can resolve schemas
  model?: string; // compile: Malloy model text
  modelPath?: string; // compile: model file path (resolves its imports)
  query?: string; // compile: query text, e.g. "run: columns -> by_position"
}

export type Reply = {id: Request['id']; sql?: string; error?: string};

export class Host {
  private connection = new DuckDBConnection('duckdb', ':memory:');

  async handle(req: Request): Promise<Reply> {
    try {
      if (req.op === 'init') {
        for (const ddl of req.setup ?? []) await this.connection.runSQL(ddl);
        return {id: req.id};
      }
      if (req.op === 'compile') {
        if (
          (req.model === undefined) === (req.modelPath === undefined) ||
          req.query === undefined
        ) {
          return {id: req.id, error: 'compile needs query and one of model, modelPath'};
        }
        const runtime = new SingleConnectionRuntime({
          connection: this.connection,
          urlReader: {
            readURL: async url => readFile(fileURLToPath(url), 'utf8'),
          },
        });
        const sql = await runtime
          .loadModel(
            req.modelPath !== undefined ? pathToFileURL(req.modelPath) : req.model!,
          )
          .loadQuery(req.query)
          .getSQL();
        return {id: req.id, sql};
      }
      return {id: req.id, error: `unknown op ${String(req.op)}`};
    } catch (e) {
      return {id: req.id, error: e instanceof Error ? e.message : String(e)};
    }
  }

  async close(): Promise<void> {
    await this.connection.close();
  }
}
