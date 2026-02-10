const fs = require('fs');

// 创建一个更有趣的图 - 一个开心的小太阳
const width = 400;
const height = 400;

let ppm = `P3\n${width} ${height}\n255\n`;

for (let y = 0; y < height; y++) {
  for (let x = 0; x < width; x++) {
    // 天空渐变背景 (浅蓝到深蓝)
    const r = Math.floor(135 + (y / height) * 50);
    const g = Math.floor(206 - (y / height) * 50);
    const b = Math.floor(235);
    
    const centerX = 200, centerY = 180;
    const dx = x - centerX, dy = y - centerY;
    const dist = Math.sqrt(dx * dx + dy * dy);
    const angle = Math.atan2(dy, dx);
    
    // 太阳光芒（8条）
    let isRay = false;
    for (let i = 0; i < 8; i++) {
      const rayAngle = (i * Math.PI / 4);
      const angleDiff = Math.abs(angle - rayAngle);
      if ((angleDiff < 0.15 || Math.abs(angleDiff - Math.PI * 2) < 0.15) && dist > 60 && dist < 100) {
        isRay = true;
        break;
      }
    }
    
    if (isRay) {
      ppm += '255 200 50 '; // 金黄色光芒
    }
    // 太阳主体
    else if (dist < 55) {
      ppm += '255 220 80 '; // 亮黄色
    }
    else if (dist < 60) {
      ppm += '255 180 50 '; // 边缘橙色
    }
    // 左眼
    else if (Math.sqrt((x-180)*(x-180) + (y-170)*(y-170)) < 12) {
      if (Math.sqrt((x-180)*(x-180) + (y-170)*(y-170)) < 6) {
        ppm += '50 50 50 '; // 瞳孔
      } else {
        ppm += '255 255 255 '; // 眼白
      }
    }
    // 右眼
    else if (Math.sqrt((x-220)*(x-220) + (y-170)*(y-170)) < 12) {
      if (Math.sqrt((x-220)*(x-220) + (y-170)*(y-170)) < 6) {
        ppm += '50 50 50 '; // 瞳孔
      } else {
        ppm += '255 255 255 '; // 眼白
      }
    }
    // 大大的笑容
    else if (y > 185 && y < 210 && x > 160 && x < 240) {
      const smileY = 190 + 20 * Math.sin((x - 160) * Math.PI / 80);
      if (Math.abs(y - smileY) < 3) {
        ppm += '200 100 50 ';
      } else {
        ppm += `${r} ${g} ${b} `;
      }
    }
    // 云朵1
    else if (Math.sqrt((x-80)*(x-80) + (y-100)*(y-100)) < 25 ||
             Math.sqrt((x-100)*(x-100) + (y-95)*(y-95)) < 20 ||
             Math.sqrt((x-60)*(x-60) + (y-95)*(y-95)) < 18) {
      ppm += '255 255 255 ';
    }
    // 云朵2
    else if (Math.sqrt((x-320)*(x-320) + (y-120)*(y-120)) < 22 ||
             Math.sqrt((x-340)*(x-340) + (y-115)*(y-115)) < 18 ||
             Math.sqrt((x-300)*(x-300) + (y-115)*(y-115)) < 16) {
      ppm += '255 255 255 ';
    }
    // 小鸟1
    else if ((Math.abs(x-150) < 8 && Math.abs(y-60) < 2) ||
             (Math.abs(x-158) < 8 && Math.abs(y-58) < 2)) {
      ppm += '80 80 80 ';
    }
    // 小鸟2
    else if ((Math.abs(x-280) < 6 && Math.abs(y-80) < 2) ||
             (Math.abs(x-286) < 6 && Math.abs(y-78) < 2)) {
      ppm += '80 80 80 ';
    }
    // 草地
    else if (y > 320) {
      const grassR = 100 + Math.floor(Math.random() * 20);
      const grassG = 180 + Math.floor(Math.random() * 30);
      const grassB = 80 + Math.floor(Math.random() * 20);
      ppm += `${grassR} ${grassG} ${grassB} `;
    }
    else {
      ppm += `${r} ${g} ${b} `;
    }
  }
  ppm += '\n';
}

fs.writeFileSync('/root/.openclaw/workspace/happy_sun.ppm', ppm);
console.log('PPM 文件已创建！');
