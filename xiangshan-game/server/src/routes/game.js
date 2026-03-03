const express = require('express');
const { get, run } = require('../db');
const auth = require('../middleware/auth');
const router = express.Router();

router.get('/progress', auth, (req, res) => {
  const p = get('SELECT * FROM game_progress WHERE user_id = ?', [req.user.id]);
  if (!p) return res.status(404).json({ error: '未找到进度' });
  res.json({
    currentChapter: p.current_chapter,
    chapterProgress: p.chapter_progress ? JSON.parse(p.chapter_progress) : {},
    pearlsCollected: JSON.parse(p.pearls_collected || '[]'),
    flags: JSON.parse(p.flags || '{}'),
    totalPlayTime: p.total_play_time
  });
});

router.post('/progress', auth, (req, res) => {
  const { currentChapter, chapterProgress, pearlsCollected, flags, totalPlayTime } = req.body;
  const sets = [];
  const params = [];
  if (currentChapter != null) { sets.push('current_chapter = ?'); params.push(currentChapter); }
  if (chapterProgress != null) { sets.push('chapter_progress = ?'); params.push(JSON.stringify(chapterProgress)); }
  if (pearlsCollected != null) { sets.push('pearls_collected = ?'); params.push(JSON.stringify(pearlsCollected)); }
  if (flags != null) { sets.push('flags = ?'); params.push(JSON.stringify(flags)); }
  if (totalPlayTime != null) { sets.push('total_play_time = ?'); params.push(totalPlayTime); }
  if (sets.length === 0) return res.json({ success: true });

  sets.push("updated_at = datetime('now')");
  params.push(req.user.id);
  run(`UPDATE game_progress SET ${sets.join(', ')} WHERE user_id = ?`, params);
  res.json({ success: true });
});

module.exports = router;
