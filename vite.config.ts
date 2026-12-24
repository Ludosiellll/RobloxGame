import { defineConfig } from 'vitest/config'

export default defineConfig({
  base: './',
  test: { include: ['tests/**/*.test.ts'] }, // у prototypes/ свои проверки: node --test
  build: { target: 'es2020', outDir: 'dist', emptyOutDir: true },
})
