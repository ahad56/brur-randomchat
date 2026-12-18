/** @type {import('tailwindcss').Config} */
module.exports = {
  content: ["./index.html", "./src/**/*.{js,ts,jsx,tsx}"],
  theme: {
    extend: {
      fontFamily: {
        sans: [
          "Inter",
          "-apple-system",
          "BlinkMacSystemFont",
          "Segoe UI",
          "Roboto",
          "sans-serif",
        ],
      },
      colors: {
        navy: {
          950: "#080F1E",
          900: "#0D172B",
          850: "#121E36",
          800: "#182744",
          700: "#24375C",
        },
      },
    },
  },
  plugins: [],
};
