const OpenAI = require("openai");

const client = new OpenAI({
  apiKey: process.env.OPENAI_API_KEY,
});

/**
 * Generate AI completion (Chat Completion)
 * @param {Array} messages - OpenAI chat messages format
 * @returns {Object} - { text, usage }
 */
async function generateCompletion(messages) {
  try {
    const response = await client.chat.completions.create({
      model: "gpt-4o-mini", // nên dùng model nhẹ & nhanh
      messages,
      temperature: 0.7,
    });

    const text = response.choices?.[0]?.message?.content || "";

    return {
      text,
      usage: response.usage || {},
    };
  } catch (error) {
    console.error("🔥 OpenAI completion error:", error);
    throw error;
  }
}

module.exports = {
  generateCompletion,
};
