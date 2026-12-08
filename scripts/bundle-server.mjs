// Собирает серверную часть в один файл для Supabase Edge Functions.
import { build } from 'esbuild'
await build({ entryPoints: ['src/server/index.ts'], bundle: true, format: 'esm', platform: 'neutral', target: 'es2022', mainFields: ['module', 'main'], outfile: 'supabase/functions/sched/index.ts', banner: { js: '// Собрано из src/server/index.ts командой npm run build. Не править вручную.' }, legalComments: 'none' })
console.log('supabase/functions/sched/index.ts готов')
