import { defineConfig } from "vitest/config";

// Focused tests for the framework-independent lib modules (api clients).
// Deliberately does not load vite.config.ts: the SvelteKit/Tailwind plugins
// are irrelevant for these pure TypeScript units.
export default defineConfig({
    test: {
        include: ["test/**/*.test.ts"],
    },
});
