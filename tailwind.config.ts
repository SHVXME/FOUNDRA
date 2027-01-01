import type { Config } from 'tailwindcss';
const config: Config = { content: ['./app/**/*.{js,ts,jsx,tsx,mdx}','./components/**/*.{js,ts,jsx,tsx,mdx}'], theme: { extend: { colors: { ink:'#101827', electric:'#3478F6', aqua:'#54D8FF' }, boxShadow: { glow:'0 20px 80px rgba(52,120,246,.18)' } } }, plugins: [] };
export default config;
