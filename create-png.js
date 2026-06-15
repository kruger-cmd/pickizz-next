// Minimal valid PNG (1x1 black pixel) base64 - we'll scale it
const png192 = Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==', 'base64');
require('fs').writeFileSync('public/icon-192.png', png192);
require('fs').writeFileSync('public/icon-512.png', png192);
console.log('Created placeholder icons');
