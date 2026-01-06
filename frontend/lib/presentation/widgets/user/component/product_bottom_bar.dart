import 'package:flutter/material.dart';

class ProductBottomBar extends StatelessWidget {
  final int quantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onChat;
  final VoidCallback onAddToCart;
  final String priceText;

  const ProductBottomBar({
    Key? key,
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
    required this.onChat,
    required this.onAddToCart,
    required this.priceText,
  }) : super(key: key);


  
  @override
  Widget build(BuildContext context) {
    
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade300)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // =======================
            // 💬 CHAT VỚI SHOP
            // =======================
            InkWell(
              onTap: onChat,
              child: Container(
                width: 70,
                height: 55,
                color: Colors.teal,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.chat_bubble_outline,
                        color: Colors.white, size: 22),
                    SizedBox(height: 4),
                    Text(
                      "Chat",
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),

            // =======================
            // 🛒 THÊM GIỎ HÀNG
            // =======================
            InkWell(
              onTap: onAddToCart,
              child: Container(
                width: 70,
                height: 55,
                color: Colors.teal.shade400,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Icon(Icons.add_shopping_cart,
                        color: Colors.white, size: 22),
                    SizedBox(height: 4),
                    Text(
                      "Thêm",
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),

            // =======================
            // 🔥 MUA NGAY
            // =======================
            Expanded(
              child: InkWell(
                onTap: () {},
                child: Container(
                  height: 55,
                  color: Colors.redAccent,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        "Mua với voucher",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        priceText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
