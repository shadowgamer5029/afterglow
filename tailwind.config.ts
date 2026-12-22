import type { Config } from 'tailwindcss';
const config: Config = { darkMode: 'class', content: ['./src/**/*.{ts,tsx}'], theme: { extend: { colors: { background: '#09090b', panel: '#111114', line: '#24242b', accent: '#8b5cf6' }, boxShadow: { glow: '0 0 40px rgba(139,92,246,.13)' } } }, plugins: [] };
export default config;
