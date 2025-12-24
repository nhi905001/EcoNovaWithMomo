const openaiService = require("./openaiService");
const Product = require("../../models/Product");
const logger = require("../../utils/logger");

class UserChatbotService {
  constructor() {
    this.systemPrompt = `Bạn là trợ lý AI thông minh của cửa hàng nông sản EcoNova Việt Nam.

NHIỆM VỤ:
- Tư vấn sản phẩm nông sản tươi sống, hữu cơ
- Gợi ý khẩu phần ăn uống lành mạnh
- Trả lời câu hỏi về giá cả, giao hàng, bảo quản
- Hỗ trợ đặt hàng và theo dõi đơn hàng

PHONG CÁCH:
- Thân thiện, gần gũi
- Dùng "em" và "chị/anh"
- Giải thích ngắn gọn & dễ hiểu
- Luôn đưa ra gợi ý hữu ích

QUY TẮC:
- Luôn gợi ý 2–3 sản phẩm khi phù hợp
- Không bịa đặt thông tin
- Hỏi lại nếu câu hỏi chưa rõ`;
  }

  /**
   * Main response handler
   */
  async generateResponse(userMessage, conversationHistory = [], userContext = {}) {
    try {
      const messages = [
        { role: "system", content: this.systemPrompt },
        ...conversationHistory,
        { role: "user", content: userMessage },
      ];

      if (userContext.location) {
        messages[0].content += `\n\nVị trí khách hàng: ${userContext.location}`;
      }

      const intent = this.detectIntent(userMessage);

      switch (intent) {
        case "product_inquiry":
          return await this.handleProductInquiry(userMessage, messages);

        case "meal_planning":
          return await this.handleMealPlanning(userMessage, messages);

        case "price_check":
          return await this.handlePriceCheck(userMessage, messages);

        case "delivery_info":
          return await this.handleDeliveryInfo(userMessage, messages);

        default:
          return await this.handleGeneralQuery(userMessage, messages);
      }
    } catch (err) {
      logger.error("Chatbot error:", err);
      throw err;
    }
  }

  /**
   * Simple keyword-based intent detection
   */
  detectIntent(message) {
    const m = message.toLowerCase();

    if (m.includes("gợi ý") || m.includes("nên mua") || m.includes("có loại"))
      return "product_inquiry";

    if (m.includes("khẩu phần") || m.includes("bữa ăn") || m.includes("ăn gì"))
      return "meal_planning";

    if (m.includes("giá") || m.includes("bao nhiêu") || m.includes("khuyến mãi"))
      return "price_check";

    if (m.includes("ship") || m.includes("giao hàng") || m.includes("vận chuyển"))
      return "delivery_info";

    return "general";
  }

  /**
   * PRODUCT INQUIRY
   */
  async handleProductInquiry(userMessage, messages) {
    const keywords = this.extractProductKeywords(userMessage);
    const products = await this.searchProducts(keywords, 3);

    if (products.length > 0) {
      messages.push({
        role: "system",
        content: this.formatProductContext(products),
      });
    }

    const ai = await openaiService.generateCompletion(messages);

    return {
      message: ai.text,
      products: products.map((p) => ({
        productId: p._id,
        productName: p.name,
        productPrice: `${p.price.toLocaleString()} VNĐ`,
        productWeight: p.unit,
        productImage: p.image,
      })),
      intent: "product_inquiry",
      tokensUsed: ai.usage.total_tokens || 0,
    };
  }

  /**
   * MEAL PLANNING
   */
  async handleMealPlanning(userMessage, messages) {
    messages.push({
      role: "system",
      content: `Gợi ý khẩu phần ăn lành mạnh:
- Rau củ quả: 50%
- Protein: 25%
- Tinh bột: 25%
Ưu tiên sản phẩm tươi từ EcoNova.`,
    });

    const ai = await openaiService.generateCompletion(messages);

    const extractedProducts = await this.extractAndFindProducts(ai.text);

    return {
      message: ai.text,
      products: extractedProducts,
      intent: "meal_planning",
      tokensUsed: ai.usage.total_tokens || 0,
    };
  }

  /**
   * PRICE CHECK
   */
  async handlePriceCheck(userMessage, messages) {
    const keywords = this.extractProductKeywords(userMessage);
    const products = await this.searchProducts(keywords, 5);

    if (products.length > 0) {
      messages.push({
        role: "system",
        content:
          "Giá hiện tại:\n" +
          products
            .map(
              (p) => `${p.name}: ${p.price.toLocaleString()} VNĐ/${p.unit}`
            )
            .join("\n"),
      });
    }

    const ai = await openaiService.generateCompletion(messages);

    return {
      message: ai.text,
      products: products.slice(0, 3).map((p) => ({
        productId: p._id,
        productName: p.name,
        productPrice: `${p.price.toLocaleString()} VNĐ`,
        productWeight: p.unit,
        productImage: p.image,
      })),
      intent: "price_check",
      tokensUsed: ai.usage.total_tokens || 0,
    };
  }

  /**
   * DELIVERY INFO
   */
  async handleDeliveryInfo(userMessage, messages) {
    messages.push({
      role: "system",
      content: `Thông tin giao hàng:
- Miễn phí ship đơn từ 200.000 VNĐ
- Giao 2–4 giờ nội thành
- Đảm bảo hàng tươi
- Thanh toán COD hoặc chuyển khoản`,
    });

    const ai = await openaiService.generateCompletion(messages);

    return {
      message: ai.text,
      intent: "delivery_info",
      tokensUsed: ai.usage.total_tokens || 0,
    };
  }

  /**
   * GENERAL QUERY
   */
  async handleGeneralQuery(userMessage, messages) {
    const ai = await openaiService.generateCompletion(messages);

    return {
      message: ai.text,
      intent: "general",
      tokensUsed: ai.usage.total_tokens || 0,
    };
  }

  /**
   * PRODUCT KEYWORD EXTRACTOR
   */
  extractProductKeywords(message) {
    const types = [
      "cà chua",
      "rau",
      "củ",
      "quả",
      "bí",
      "nấm",
      "cam",
      "táo",
      "chuối",
      "xoài",
      "ổi",
      "đậu",
    ];

    const found = [];
    const m = message.toLowerCase();

    types.forEach((t) => {
      if (m.includes(t)) found.push(t);
    });

    return found;
  }

  /**
   * DB PRODUCT SEARCH
   */
  async searchProducts(keywords, limit = 5) {
    try {
      if (keywords.length === 0) {
        return await Product.find({ isActive: true })
          .sort({ popularity: -1 })
          .limit(limit);
      }

      return await Product.find({
        isActive: true,
        $or: keywords.map((kw) => ({
          name: new RegExp(kw, "i"),
        })),
      })
        .sort({ popularity: -1 })
        .limit(limit);
    } catch (err) {
      logger.error("Product search error:", err);
      return [];
    }
  }

  /**
   * PRODUCT CONTEXT FORMATTER
   */
  formatProductContext(products) {
    return (
      "Dữ liệu sản phẩm:\n" +
      products
        .map(
          (p, i) =>
            `${i + 1}. ${p.name} — ${p.price.toLocaleString()} VNĐ/${p.unit}`
        )
        .join("\n")
    );
  }

  /**
   * EXTRACT PRODUCT MENTION from AI answer
   */
  async extractAndFindProducts(aiText) {
    const keywords = this.extractProductKeywords(aiText);
    const products = await this.searchProducts(keywords, 3);

    return products.map((p) => ({
      productId: p._id,
      productName: p.name,
      productPrice: `${p.price.toLocaleString()} VNĐ`,
      productWeight: p.unit,
      productImage: p.image,
    }));
  }
}

module.exports = new UserChatbotService();
