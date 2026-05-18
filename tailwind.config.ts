import type { Config } from "tailwindcss";

export default {
  content: ["./src/**/*.{js,ts,jsx,tsx,mdx}"],
  theme: {
    extend: {
      colors: {
        eu: {
          blue: "#003399",
          gold: "#FFCC00",
        },
      },
    },
  },
  plugins: [],
} satisfies Config;
