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
          primary: '#0A3E5F',
          'primary-content': '#FFFFFF',
          secondary: '#26ABE2',
          'secondary-content': '#FFFFFF',
          accent: '#97067F',
          'accent-content': '#FFFFFF',
          neutral: '#111827',
          'neutral-content': '#FFFFFF',
          'base-100': '#ffffff',
          'base-200': '#F1FAFF',
          'base-300': '#D9F3FF',
          'base-content': '#374151',
          info: '#26ABE2',
          success: '#22C55E',
          warning: '#FF9F1C',
          error: '#EF4444',
          '--rounded-btn': '0.25rem',
          '--tab-border': '2px',
          '--tab-radius': '.5rem'
        }
      }
    ]
  }
}
