import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';

const bffTarget = process.env.VITE_API_PROXY_TARGET || 'http://127.0.0.1:8010';
const coreApiTarget = process.env.VITE_CORE_API_PROXY_TARGET || 'http://127.0.0.1:8000';

export default defineConfig({
  plugins: [react()],
  define: {
    __MINDCLOCK_WEB_BUILD_ID__: JSON.stringify(
      process.env.MINDCLOCK_WEB_BUILD_ID || '2026.12.19-t194'
    ),
  },
  build: {
    rollupOptions: {
      output: {
        manualChunks(id) {
          if (id.includes('node_modules/katex')) {
            return 'vendor-katex';
          }
          if (id.includes('node_modules/react') || id.includes('node_modules/scheduler')) {
            return 'vendor-react';
          }
          return undefined;
        },
      },
    },
  },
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
