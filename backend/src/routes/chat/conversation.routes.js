const express = require('express');
const Conversation = require('../../chat/models/Conversation');
const Message = require('../../chat/models/Message'); 

const { authenticateToken } = require('../../middlewares/auth.middleware');

const router = express.Router();

/**
 * =========================
 * GET /api/chat/conversations
 * CHAT LIST
 * =========================
 */
router.get('/', authenticateToken, async (req, res) => {
  try {
    const userId = req.user.id;

    const conversations = await Conversation.find({
      isActive: true,
      $or: [{ userId }, { sellerId: userId }],
    })
      .sort({ updatedAt: -1 })
      .lean();

    res.json({
      success: true,
      conversations,
    });
  } catch (err) {
    console.error('❌ LOAD CONVERSATIONS ERROR:', err);
    res.status(500).json({
      success: false,
      message: 'Failed to load conversations',
    });
  }
});

/**
 * =========================
 * POST /api/chat/conversations
 * GET OR CREATE CONVERSATION
 * =========================
 */
router.post('/', authenticateToken, async (req, res) => {
  try {
    const userId = req.user.id;
    const { sellerId } = req.body;

    if (!sellerId) {
      return res.status(400).json({
        success: false,
        message: 'Missing sellerId',
      });
    }

    let conversation = await Conversation.findOne({
      userId,
      sellerId,
      type: 'user_seller',
      isActive: true,
    });

    if (!conversation) {
      conversation = await Conversation.create({
        userId,
        sellerId,
        type: 'user_seller',
        isActive: true,
        lastMessage: {
          content: '',
          type: 'text',
          timestamp: new Date(),
        },
      });
    }

    res.json({
      success: true,
      conversation,
    });
  } catch (err) {
    console.error('❌ CREATE CONVERSATION ERROR:', err);
    res.status(500).json({
      success: false,
      message: 'Failed to create conversation',
    });
  }
});

module.exports = router;