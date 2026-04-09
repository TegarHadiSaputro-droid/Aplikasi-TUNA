from fastapi import FastAPI
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
import base64
import numpy as np
import cv2
import mediapipe as mp
from mediapipe.tasks import python
from mediapipe.tasks.python import vision

app = FastAPI()

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_methods=["*"],
    allow_headers=["*"],
)

class ImageData(BaseModel):
    image: str

base_options = python.BaseOptions(model_asset_path='hand_landmarker.task')
options = vision.HandLandmarkerOptions(
    base_options=base_options,
    num_hands=1,
    min_hand_detection_confidence=0.5,
    min_hand_presence_confidence=0.5,
    min_tracking_confidence=0.5
)
detector = vision.HandLandmarker.create_from_options(options)

def get_finger_states(lm):
    fingers = []
    fingers.append(1 if lm[4].x < lm[3].x else 0)
    for tip, pip in [(8,6),(12,10),(16,14),(20,18)]:
        fingers.append(1 if lm[tip].y < lm[pip].y else 0)
    return fingers

def classify_sign(lm):
    f = get_finger_states(lm)
    total = sum(f)
    if total == 0: return 'Halo', 0.9
    elif f == [0,1,1,1,1]: return 'Terima kasih', 0.9
    elif f == [1,0,0,0,1]: return 'Aku sayang kamu', 0.9
    elif f == [0,1,0,0,0]: return 'Satu', 0.85
    elif f == [0,1,1,0,0]: return 'Dua', 0.85
    elif f == [0,1,1,1,0]: return 'Tiga', 0.85
    elif total == 5: return 'Lima', 0.85
    elif f == [1,1,0,0,0]: return 'Tolong', 0.85
    elif f == [0,0,0,0,1]: return 'Tidak', 0.85
    elif f == [1,0,0,0,0]: return 'Iya', 0.85
    elif f == [1,1,1,0,0]: return 'Maaf', 0.85
    elif f == [0,1,0,0,1]: return 'Nama saya', 0.85
    elif f == [1,1,1,1,0]: return 'Selamat datang', 0.85
    else: return '', 0.0

def get_landmarks(lm, img_w, img_h):
    return [{'x': l.x * img_w, 'y': l.y * img_h} for l in lm]

@app.post('/predict')
async def predict(data: ImageData):
    try:
        img_bytes = base64.b64decode(data.image)
        np_arr = np.frombuffer(img_bytes, np.uint8)
        frame = cv2.imdecode(np_arr, cv2.IMREAD_COLOR)
        if frame is None:
            return {'sign': '', 'confidence': 0, 'hand_detected': False, 'landmarks': [], 'bbox': None}
        h, w = frame.shape[:2]
        rgb = cv2.cvtColor(frame, cv2.COLOR_BGR2RGB)
        mp_image = mp.Image(image_format=mp.ImageFormat.SRGB, data=rgb)
        result = detector.detect(mp_image)
        if result.hand_landmarks:
            lm = result.hand_landmarks[0]
            sign, confidence = classify_sign(lm)
            landmarks = get_landmarks(lm, w, h)
            xs = [p['x'] for p in landmarks]
            ys = [p['y'] for p in landmarks]
            pad = 20
            bbox = {
                'x': max(0, min(xs)-pad),
                'y': max(0, min(ys)-pad),
                'w': min(w, max(xs)+pad) - max(0, min(xs)-pad),
                'h': min(h, max(ys)+pad) - max(0, min(ys)-pad),
            }
            return {'sign': sign, 'confidence': confidence, 'hand_detected': True, 'landmarks': landmarks, 'bbox': bbox, 'img_w': w, 'img_h': h}
        return {'sign': '', 'confidence': 0, 'hand_detected': False, 'landmarks': [], 'bbox': None, 'img_w': w, 'img_h': h}
    except Exception as e:
        return {'sign': '', 'confidence': 0, 'hand_detected': False, 'landmarks': [], 'bbox': None, 'error': str(e)}

@app.get('/')
def root():
    return {'status': 'SignBridge backend running!', 'version': '3.0'}