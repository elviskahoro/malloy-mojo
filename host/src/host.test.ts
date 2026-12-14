import {test} from 'node:test';
import assert from 'node:assert';
import {Host} from './host';

const COLUMNS = `source: columns is duckdb.table('information_schema.columns') extend {
  view: by_position is {
    select: table_schema, table_name, column_name, data_type, ordinal_position
    order_by: ordinal_position
  }
}`;

test('dotted information_schema table compiles', async () => {
  const host = new Host();
  const r = await host.handle({
    id: 1,
    op: 'compile',
    model: COLUMNS,
    query: 'run: columns -> by_position',
  });
  await host.close();
  assert.ok(r.sql?.includes('information_schema.columns'), JSON.stringify(r));
  assert.ok(r.sql?.includes('ORDER BY 5'), r.sql);
});

test('stub table from init compiles with aggregates', async () => {
  const host = new Host();
  await host.handle({
    id: 1,
    op: 'init',
    setup: ['create table emails(message_id varchar, direction varchar)'],
  });
  const r = await host.handle({
    id: 2,
    op: 'compile',
    model: `source: e is duckdb.table('emails') extend { measure: n is count() }`,
    query: 'run: e -> { group_by: direction aggregate: n }',
  });
  await host.close();
  assert.ok(r.sql?.includes('COUNT(1)'), JSON.stringify(r));
});

test('errors come back as replies', async () => {
  const host = new Host();
  const r = await host.handle({id: 3, op: 'compile', model: 'source: x is', query: 'run: x'});
  await host.close();
  assert.ok(r.error, JSON.stringify(r));
});
