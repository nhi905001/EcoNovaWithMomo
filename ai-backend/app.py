import os
import cv2
import time
import numpy as np
from flask import Flask, request, jsonify
from werkzeug.utils import secure_filename
from tensorflow.keras.models import load_model
from ultralytics import YOLO

app = Flask(__name__)

UPLOAD_FOLDER = 'uploads'
YOLO_MODEL_PATH = 'models/best.pt'
CNN_MODEL_PATH = 'models/best_food_freshness_model.h5'

os.makedirs(UPLOAD_FOLDER, exist_ok=True)
app.config['UPLOAD_FOLDER'] = UPLOAD_FOLDER

LABEL_MAPPING = {
    'bean': 'Đậu', 'bitter_gourd': 'Khổ qua', 'bottle_gourd': 'Bầu',
    'brinjal': 'Cà tím', 'broccoli': 'Bông cải xanh', 'cabbage': 'Bắp cải',
    'capsicum': 'Ớt chuông', 'carrot': 'Cà rốt', 'cauliflower': 'Bông cải trắng',
    'cucumber': 'Dưa chuột', 'papaya': 'Đu đủ', 'potato': 'Khoai tây',
    'pumpkin': 'Bí đỏ', 'radish': 'Củ cải', 'tomato': 'Cà chua',
    'apple': 'Táo', 'banana': 'Chuối', 'orange': 'Cam',
    'beef': 'Thịt bò', 'pork': 'Thịt heo', 'chicken': 'Thịt gà', 'fish': 'Cá',
    'fresh': 'Tươi sống', 'spoiled': 'Có dấu hiệu hỏng'
}

def translate(label):
    return LABEL_MAPPING.get(label.lower(), label.capitalize())

print("🚀 Loading models...")
yolo_model = YOLO(YOLO_MODEL_PATH)
cnn_model = load_model(CNN_MODEL_PATH)
print("✅ Models loaded successfully!")

MEAT_CLASSES = {'beef', 'pork', 'chicken', 'fish'}

@app.route('/health', methods=['GET'])
def health_check():
    """Health check endpoint"""
    return jsonify({
        'status': 'healthy',
        'timestamp': time.time(),
        'models_loaded': True
    })

@app.route('/api/classify', methods=['POST'])
def classify_image():
    """
    Classify image và detect freshness (nếu là thịt/cá)
    Response format khớp với Dart frontend
    """
    try:
        if 'file' not in request.files:
            return jsonify({
                'success': False,
                'error': 'No file provided'
            }), 400

        file = request.files['file']
        if file.filename == '':
            return jsonify({
                'success': False,
                'error': 'Empty filename'
            }), 400

        filename = secure_filename(file.filename)
        path = os.path.join(app.config['UPLOAD_FOLDER'], filename)
        file.save(path)

        start = time.time()

        # Step 1: YOLO - Detect product
        yolo_result = yolo_model(path, conf=0.3)
        product_label = None

        if len(yolo_result[0].boxes) > 0:
            box = yolo_result[0].boxes[0]
            product_label = yolo_model.names[int(box.cls)]
        else:
            product_label = 'unknown'

        # Step 2: CNN - Check freshness (chỉ với thịt/cá)
        freshness = None
        is_fresh = None
        confidence = None

        if product_label in MEAT_CLASSES:
            img = cv2.imread(path)
            img_resized = cv2.resize(img, (224, 224))
            img_array = np.expand_dims(img_resized, axis=0) / 255.0

            cnn_preds = cnn_model.predict(img_array, verbose=0)
            freshness_label = ['fresh', 'spoiled'][np.argmax(cnn_preds[1])]
            freshness_conf = float(np.max(cnn_preds[1]))

            freshness = translate(freshness_label)
            is_fresh = freshness_label == 'fresh'
            confidence = round(freshness_conf, 2)

        inference_time = int((time.time() - start) * 1000)
        
        # Cleanup
        try:
            os.remove(path)
        except:
            pass

        # Response format khớp với Dart
        return jsonify({
            'success': True,
            'product_label': translate(product_label),
            'freshness': freshness,
            'is_fresh': is_fresh,
            'confidence': confidence,
            'inference_time_ms': inference_time
        })

    except Exception as e:
        print(f"❌ Error in classify_image: {str(e)}")
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500

@app.route('/api/feedback', methods=['POST'])
def submit_feedback():
    """Nhận feedback từ user để cải thiện model"""
    try:
        data = request.get_json()
        predicted_label = data.get('predicted_label')
        correct_label = data.get('correct_label')
        confidence = data.get('confidence')
        timestamp = data.get('timestamp')

        # TODO: Lưu vào database hoặc file
        print(f"📝 Feedback received:")
        print(f"   Predicted: {predicted_label}")
        print(f"   Correct: {correct_label}")
        print(f"   Confidence: {confidence}")
        print(f"   Time: {timestamp}")

        return jsonify({
            'success': True,
            'message': 'Feedback received'
        })

    except Exception as e:
        return jsonify({
            'success': False,
            'error': str(e)
        }), 500

if __name__ == '__main__':
    print("=" * 50)
    print("🤖 AI Classification Server")
    print("=" * 50)
    print(f"📡 Server: http://0.0.0.0:8000")
    print(f"🔍 YOLO Model: {YOLO_MODEL_PATH}")
    print(f"🧠 CNN Model: {CNN_MODEL_PATH}")
    print(f"🥩 Meat classes with freshness: {MEAT_CLASSES}")
    print("=" * 50)
    app.run(host='0.0.0.0', port=8000, debug=True)