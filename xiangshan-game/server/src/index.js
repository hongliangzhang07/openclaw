const express = require('express');
const cors = require('cors');
const path = require('path');
const { initDb } = require('./db');

async function start() {
  await initDb();
  console.log('✅ 数据库初始化完成');

  const app = express();
  const PORT = process.env.PORT || 3001;

  app.use(cors());
  app.use(express.json());
  app.use(express.static(path.join(__dirname, '..', 'public')));

  // API routes
  app.use('/api/auth', require('./routes/auth'));
  app.use('/api/game', require('./routes/game'));
  app.use('/api/collection', require('./routes/collection'));
  app.use('/api/ai', require('./routes/ai'));
  app.use('/api/points', require('./routes/points'));
  app.use('/api/shop', require('./routes/shop'));
  app.use('/api/exchange', require('./routes/exchange'));
  app.use('/api/checkin', require('./routes/checkin'));
  app.use('/api/image', require('./routes/image'));
  app.use('/api/wall', require('./routes/wall'));

  app.get('/api/health', (req, res) => {
    res.json({ status: 'ok', name: '海上仙山·象山奇遇', version: '2.0.0' });
  });

  app.use((err, req, res, next) => {
    console.error('Server error:', err);
    res.status(500).json({ error: '服务器内部错误' });
  });

  // SPA fallback — only for non-API routes
  app.get('*', (req, res) => {
    if (req.path.startsWith('/api/')) {
      return res.status(404).json({ error: 'API not found' });
    }
    const indexPath = path.join(__dirname, '..', 'public', 'index.html');
    res.sendFile(indexPath, (err) => {
      if (err) res.status(404).json({ error: 'Not found' });
    });
  });

  app.listen(PORT, '0.0.0.0', () => {
    console.log(`🏝️ 海上仙山·象山奇遇 v2.0 服务已启动: http://0.0.0.0:${PORT}`);
  });
}

start().catch(err => {
  console.error('启动失败:', err);
  process.exit(1);
});
