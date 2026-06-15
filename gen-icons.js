const { createCanvas } = require('canvas');
const fs = require('fs');

function generateIcon(size) {
  const canvas = createCanvas(size, size);
  const ctx = canvas.getContext('2d');
  
  // Background
  ctx.fillStyle = '#000000';
  ctx.fillRect(0, 0, size, size);
  
  // Camera body
  const centerX = size / 2;
  const centerY = size / 2 - size * 0.1;
  const bodyRadius = size * 0.22;
  
  ctx.beginPath();
  ctx.arc(centerX, centerY, bodyRadius, 0, Math.PI * 2);
  ctx.fillStyle = 'rgba(255, 255, 255, 0.1)';
  ctx.fill();
  ctx.strokeStyle = '#fff';
  ctx.lineWidth = size * 0.03;
  ctx.stroke();
  
  // Lens
  ctx.beginPath();
  ctx.arc(centerX, centerY, bodyRadius * 0.5, 0, Math.PI * 2);
  ctx.strokeStyle = '#fff';
  ctx.lineWidth = size * 0.025;
  ctx.stroke();
  
  // Lens inner
  ctx.beginPath();
  ctx.arc(centerX, centerY, bodyRadius * 0.25, 0, Math.PI * 2);
  ctx.fillStyle = '#fff';
  ctx.fill();
  
  // Flash
  const flashX = centerX + bodyRadius * 0.8;
  const flashY = centerY - bodyRadius * 0.8;
  ctx.beginPath();
  ctx.moveTo(flashX, flashY - size * 0.04);
  ctx.lineTo(flashX - size * 0.025, flashY + size * 0.02);
  ctx.lineTo(flashX + size * 0.025, flashY + size * 0.02);
  ctx.closePath();
  ctx.fillStyle = '#fff';
  ctx.fill();
  
  // Save
  const buffer = canvas.toBuffer('image/png');
  fs.writeFileSync(`public/icon-${size}.png`, buffer);
  console.log(`Generated icon-${size}.png`);
}

generateIcon(192);
generateIcon(512);
