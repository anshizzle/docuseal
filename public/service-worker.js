self.addEventListener('install', () => {
  console.log('E-Sign App installed')
})

self.addEventListener('activate', () => {
  console.log('E-Sign App activated')
})

self.addEventListener('fetch', (event) => {
  event.respondWith(fetch(event.request))
})
