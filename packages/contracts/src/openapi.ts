import { writeFile } from 'node:fs/promises'
import { openApi } from './spec.js'

await writeFile(new URL('../openapi/v1.json', import.meta.url), JSON.stringify(openApi(), null, 2) + '\n')
