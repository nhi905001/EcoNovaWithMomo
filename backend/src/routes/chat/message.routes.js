const express = require('express');
const Message = require('../../chat/models/Message');
const { authenticateToken } = require('../../middlewares/auth.middleware');

const router = express.Router();

/**
 * GET messages of a conversation
 * /api/chat/conversations/:conversationId/messages
 */
router.get('/:conversationId/messages', authenticateToken, async (req, res) => {
  try {
    const { conversationId } = req.params;
    const limit = parseInt(req.query.limit) || 50;

    const messages = await Message.find({ conversationId })
      .sort({ createdAt: -1 })
      .limit(limit)
      .lean();

    res.json({
      success: true,
      messages: messages.reverse(), // đúng thứ tự chat
    });
  } catch (err) {
    console.error('Load messages error:', err);
    res.status(500).json({
      success: false,
      message: 'Failed to load messages',
    });
  }
});

module.exports = router;