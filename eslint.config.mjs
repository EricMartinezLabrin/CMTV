import js from '@eslint/js'
import { defineConfig, globalIgnores } from 'eslint/config'
import tseslint from 'typescript-eslint'

export default defineConfig(
  globalIgnores(['**/dist/', '**/.next/', '**/.turbo/', '**/coverage/', 'packages/db/src/generated/']),
  js.configs.recommended,
  tseslint.configs.recommended,
)
