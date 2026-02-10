const fs = require('fs');

// 创建一个简单的 PPM 格式图片（纯文本格式，任何系统都能生成）
const width = 400;
const height = 400;

let ppm = `P3\n${width} ${height}\n255\n`;

for (let y = 0; y < height; y++) {
  for (let x = 0; x < width; x++) {
    // 渐变背景
    const r = Math.floor(255 - (y / height) * 75);
    const g = Math.floor(229 - (y / height) * 14);
    const b = Math.floor(180 + (y / height) * 75);
    
    const centerX = 200, centerY = 200;
    const dx = x - centerX, dy = y - centerY;
    const dist = Math.sqrt(dx * dx + dy * dy);
    
    // 机器人身体（蓝色圆圈）
    if (dist < 70 && dist > 67) {
      ppm += '58 144 226 ';
    } else if (dist < 67) {
      ppm += '74 144 226 ';
    }
    // 左眼
    else if (Math.sqrt((x-180)*(x-180) + (y-190)*(y-190)) < 18) {
      if (Math.sqrt((x-185)*(x-185) + (y-185)*(y-185)) < 8) {
        ppm += '44 62 80 '; // 瞳孔
      } else {
        ppm += '255 255 255 '; // 眼白
      }
    }
    // 右眼
    else if (Math.sqrt((x-220)*(x-220) + (y-190)*(y-190)) < 18) {
      if (Math.sqrt((x-225)*(x-225) + (y-185)*(y-185)) < 8) {
        ppm += '44 62 80 '; // 瞳孔
      } else {
        ppm += '255 255 255 '; // 眼白
      }
    }
    // 微笑
    else if (y > 210 && y < 230 && x > 170 && x < 230) {
      const smileY = 215 + 15 * Math.sin((x - 170) * Math.PI / 60);
      if (Math.abs(y - smileY) < 2) {
        ppm += '44 62 80 ';
      } else {
        ppm += `${r} ${g} ${b} `;
      }
    }
    // 天线
    else if (x > 198 && x < 202 && y > 90 && y < 130) {
      ppm += '231 76 60 ';
    }
    // 天线球
    else if (Math.sqrt((x-200)*(x-200) + (y-90)*(y-90)) < 8) {
      ppm += '231 76 60 ';
    }
    // 星星位置
    else if ((Math.abs(x-80) < 3 && Math.abs(y-100) < 10) || 
             (Math.abs(x-80) < 10 && Math.abs(y-100) < 3)) {
      ppm += '241 196 15 ';
    }
    else if ((Math.abs(x-320) < 3 && Math.abs(y-120) < 8) || 
             (Math.abs(x-320) < 8 && Math.abs(y-120) < 3)) {
      ppm += '241 196 15 ';
    }
    else {
      ppm += `${r} ${g} ${b} `;
    }
  }
  ppm += '\n';
}

fs.writeFileSync('/root/.openclaw/workspace/my_mood.ppm', ppm);
console.log('PPM 文件已创建！');
