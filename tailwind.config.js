module.exports = {
  future: {
    hoverOnlyWhenSupported: true
  },
  theme: {
    extend: {
      fontFamily: {
        sans: ['Poppins', 'ui-sans-serif', 'system-ui', 'sans-serif'],
        heading: ['Oswald', 'ui-sans-serif', 'system-ui', 'sans-serif']
      }
    }
  },
  plugins: [
    require('daisyui')
  ],
  daisyui: {
    themes: [
      {
        esign: {
          'color-scheme': 'light',
          primary: '#1a1a2e',
          secondary: '#0066cc',
          accent: '#38b6d4',
          neutral: '#1a1a2e',
          'base-100': '#ffffff',
          'base-200': '#f5f5f5',
          'base-300': '#e2e8f0',
          'base-content': '#1a1a2e',
          '--rounded-btn': '1.9rem',
          '--tab-border': '2px',
          '--tab-radius': '.5rem'
        }
      }
    ]
  }
}
