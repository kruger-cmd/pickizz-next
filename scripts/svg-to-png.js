const fs = require('fs');
const path = require('path');
const { createCanvas, loadImage } = require('canvas');

const ICONS_DIR = path.join(__dirname, '../public/icons');
const sizes = [72, 96, 128, 144, 152, 192, 384, 512];

async function convertSvgToPng(svgPath, pngPath, size) {
  try {
    const svg = fs.readFileSync(svgPath, 'utf-8');
    const img = await loadImage(Buffer.from(svg));
    const canvas = createCanvas(size, size);
    const ctx = canvas.getContext('2d');
    ctx.drawImage(img, 0, 0, size, size);
    const buffer = canvas.toBuffer('image/png');
    fs.writeFileSync(pngPath, buffer);
    console.log(`✓ Converted ${path.basename(pngPath)}`);
  } catch (err) {
    console.error(`Failed to convert ${svgPath}:`, err.message);
  }
}

async function main() {
  console.log('Converting SVGs to PNGs...');
  
  for (const size of sizes) {
    const svgPath = path.join(ICONS_DIR, `icon-${size}.svg`);
    const pngPath = path.join(ICONS_DIR, `icon-${size}.png`);
    if (fs.existsSync(svgPath)) {
      await convertSvgToPng(svgPath, pngPath, size);
    }
  }

  // Badge
  const badgeSvg = path.join(ICONS_DIR, 'badge-72.svg');
  const badgePng = path.join(ICONS_DIR, 'badge-72.png');
  if (fs.existsSync(badgeSvg)) {
    await convertSvgToPng(badgeSvg, badgePng, 72);
  }

  console.log('\nPNG conversion complete!');
}

main().catch(console.error);