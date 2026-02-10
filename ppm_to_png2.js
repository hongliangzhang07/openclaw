const fs = require('fs');
const zlib = require('zlib');

// 读取 PPM 文件
const ppm = fs.readFileSync('/root/.openclaw/workspace/happy_sun.ppm', 'utf8');
const lines = ppm.split('\n');
const [width, height] = lines[1].split(' ').map(Number);

// 解析像素数据
const pixels = [];
for (let i = 3; i < lines.length; i++) {
  if (lines[i].trim()) {
    const values = lines[i].trim().split(/\s+/).map(Number);
    pixels.push(...values);
  }
}

// 创建 PNG 数据
const pngData = Buffer.alloc(width * height * 4);
for (let i = 0; i < width * height; i++) {
  pngData[i * 4] = pixels[i * 3];     // R
  pngData[i * 4 + 1] = pixels[i * 3 + 1]; // G
  pngData[i * 4 + 2] = pixels[i * 3 + 2]; // B
  pngData[i * 4 + 3] = 255;           // A
}

// 手动构建 PNG 文件
function createPNG(width, height, data) {
  const signature = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
  
  // IHDR chunk
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8;  // bit depth
  ihdr[9] = 6;  // color type (RGBA)
  ihdr[10] = 0; // compression
  ihdr[11] = 0; // filter
  ihdr[12] = 0; // interlace
  
  const ihdrChunk = createChunk('IHDR', ihdr);
  
  // IDAT chunk - 压缩图像数据
  const scanlines = Buffer.alloc(height * (1 + width * 4));
  for (let y = 0; y < height; y++) {
    scanlines[y * (1 + width * 4)] = 0; // filter type
    data.copy(scanlines, y * (1 + width * 4) + 1, y * width * 4, (y + 1) * width * 4);
  }
  
  const compressed = zlib.deflateSync(scanlines, { level: 9 });
  const idatChunk = createChunk('IDAT', compressed);
  
  // IEND chunk
  const iendChunk = createChunk('IEND', Buffer.alloc(0));
  
  return Buffer.concat([signature, ihdrChunk, idatChunk, iendChunk]);
}

function createChunk(type, data) {
  const length = Buffer.alloc(4);
  length.writeUInt32BE(data.length, 0);
  
  const typeBuffer = Buffer.from(type, 'ascii');
  const crc = calculateCRC(Buffer.concat([typeBuffer, data]));
  const crcBuffer = Buffer.alloc(4);
  crcBuffer.writeUInt32BE(crc, 0);
  
  return Buffer.concat([length, typeBuffer, data, crcBuffer]);
}

function calculateCRC(data) {
  let crc = 0xFFFFFFFF;
  for (let i = 0; i < data.length; i++) {
    crc ^= data[i];
    for (let j = 0; j < 8; j++) {
      crc = (crc & 1) ? (0xEDB88320 ^ (crc >>> 1)) : (crc >>> 1);
    }
  }
  return (crc ^ 0xFFFFFFFF) >>> 0;
}

const png = createPNG(width, height, pngData);
fs.writeFileSync('/root/.openclaw/workspace/happy_sun.png', png);
console.log('PNG 文件已创建！');
