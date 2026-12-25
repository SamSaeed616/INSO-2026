import { runContent } from './content-sync.js';

await runContent(true, process.argv.slice(2));
