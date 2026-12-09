import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

const bffTarget = process.env.VITE_API_PROXY_TARGET || 'http://127.0.0.1:8010';
const coreApiTarget = process.env.VITE_CORE_API_PROXY_TARGET || 'http://127.0.0.1:8000';

export default defineConfig({
  plugins: [react()],
  server: {
    port: 5174,
    proxy: {
      '/api': {
        target: bffTarget,
        changeOrigin: true,
      },
      '/ws': {
        target: bffTarget.replace(/^http/, 'ws'),
        ws: true,
      },
      '/v1': {
        target: coreApiTarget,
        changeOrigin: true,
      },
      '/download': {
        target: coreApiTarget,
        changeOrigin: true,
      },
    },
  },
  test: {
    environment: 'jsdom',
    globals: true,
    setupFiles: ['./src/testSetup.ts'],
  },
});
