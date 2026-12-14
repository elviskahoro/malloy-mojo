import type {
  Connection,
  FetchSchemaOptions,
  SQLSourceDef,
  TableSourceDef,
  MalloyQueryData,
  QueryRunStats,
  PersistSQLResults,
  StreamingConnection,
  PooledConnection,
} from '@malloydata/malloy';
import {makeDigest} from '@malloydata/malloy';

type ConnectionMetadata = Awaited<ReturnType<Connection['fetchMetadata']>>;
type TableMetadata = Awaited<ReturnType<Connection['fetchTableMetadata']>>;
type Field = TableSourceDef['fields'][number];

/** Columns of a table: name -> DuckDB type name (varchar, bigint, timestamp, ...). */
export type TableSchema = Record<string, string>;

/** information_schema.columns, which models read to list a database's columns. */
const BUILTIN: Record<string, TableSchema> = {
  'information_schema.columns': {
    table_catalog: 'varchar',
    table_schema: 'varchar',
    table_name: 'varchar',
    column_name: 'varchar',
    ordinal_position: 'integer',
    column_default: 'varchar',
    is_nullable: 'varchar',
    data_type: 'varchar',
  },
};

function field(name: string, duckdbType: string): Field {
  const t = duckdbType.toLowerCase();
  if (/^(tinyint|smallint|integer|int|int[1248]|utinyint|usmallint|uinteger)$/.test(t)) {
    return {name, type: 'number', numberType: 'integer'};
  }
  if (/^(bigint|ubigint|hugeint|uhugeint)$/.test(t)) {
    return {name, type: 'number', numberType: 'bigint'};
  }
  if (/^(double|float|real|float[48]|decimal.*|numeric.*)$/.test(t)) {
    return {name, type: 'number', numberType: 'float'};
  }
  if (t === 'boolean' || t === 'bool') return {name, type: 'boolean'};
  if (t === 'date') return {name, type: 'date'};
  if (t.startsWith('timestamp')) return {name, type: 'timestamp'};
  if (/^(varchar|text|string|char.*|uuid)$/.test(t)) return {name, type: 'string'};
  return {name, type: 'sql native', rawType: t};
}

/**
 * A DuckDB-dialect connection that never runs SQL. The compiler only needs table
 * schemas, so they are declared up front; nothing executes locally.
 */
export class SchemaConnection implements Connection {
  private tables: Record<string, TableSchema> = {...BUILTIN};

  constructor(readonly name = 'duckdb') {}

  declare(tables: Record<string, TableSchema>): void {
    Object.assign(this.tables, tables);
  }

  get dialectName(): string {
    return 'duckdb';
  }

  getDigest(): string {
    return makeDigest('schema-connection', JSON.stringify(this.tables));
  }

  private lookup(path: string): TableSchema | undefined {
    const bare = path.replace(/^main\./, '');
    return this.tables[path] ?? this.tables[bare] ?? this.tables[`main.${bare}`];
  }

  async fetchSchemaForTables(
    tables: Record<string, string>,
    _options?: FetchSchemaOptions,
  ): Promise<{schemas: Record<string, TableSourceDef>; errors: Record<string, string>}> {
    const schemas: Record<string, TableSourceDef> = {};
    const errors: Record<string, string> = {};
    for (const [key, path] of Object.entries(tables)) {
      const cols = this.lookup(path);
      if (cols === undefined) {
        errors[key] = `table ${path} is not declared; add it to init.tables`;
        continue;
      }
      schemas[key] = {
        type: 'table',
        name: key,
        dialect: this.dialectName,
        tablePath: path,
        connection: this.name,
        fields: Object.entries(cols).map(([n, t]) => field(n, t)),
      };
    }
    return {schemas, errors};
  }

  async fetchSchemaForSQLStruct(): Promise<{error: string}> {
    return {error: 'SQL sources need a database; declare a table instead'};
  }

  async runSQL(): Promise<MalloyQueryData> {
    throw new Error('this connection compiles only; it does not run SQL');
  }

  isPool(): this is PooledConnection {
    return false;
  }
  canPersist(): this is PersistSQLResults {
    return false;
  }
  canStream(): this is StreamingConnection {
    return false;
  }
  async close(): Promise<void> {}
  async idle(): Promise<void> {}
  async estimateQueryCost(): Promise<QueryRunStats> {
    return {};
  }
  fetchMetadata = async (): Promise<ConnectionMetadata> => ({});
  fetchTableMetadata = async (): Promise<TableMetadata> => ({});
}
export type {SQLSourceDef};
