import * as readline from 'node:readline';
import {Host, Request} from './host';

// One JSON request per line on stdin, one JSON reply per line on stdout. Requests
// are handled in order; the process exits when stdin closes.
async function main(): Promise<void> {
  const host = new Host();
  const lines = readline.createInterface({input: process.stdin});
  let chain: Promise<void> = Promise.resolve();
  for await (const line of lines) {
    if (!line.trim()) continue;
    chain = chain.then(async () => {
      let reply;
      try {
        reply = await host.handle(JSON.parse(line) as Request);
      } catch (e) {
        reply = {id: null, error: `bad request: ${String(e)}`};
      }
      process.stdout.write(JSON.stringify(reply) + '\n');
    });
  }
  await chain;
  await host.close();
}

void main();
