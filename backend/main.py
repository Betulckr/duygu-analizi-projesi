from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel
from transformers import AutoTokenizer, AutoModelForSequenceClassification
import torch
import torch.nn.functional as F
import psycopg2
import psycopg2.extras
import time
import os
from datetime import datetime, timedelta
from dotenv import load_dotenv

load_dotenv()

#Uygulama Kurulumu
app = FastAPI(title="Türkçe Duygu Analizi API")
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

#Model Yükleme

MODEL_PATH = "./saved_berturk_trsav1_model"
tokenizer = AutoTokenizer.from_pretrained(MODEL_PATH, use_fast=False)
model = AutoModelForSequenceClassification.from_pretrained(MODEL_PATH)
model.eval() #tahmin modu

id2label = {0: "negatif", 1: "nötr", 2: "pozitif"}

#Giriş Bilgileri
ADMIN_USERNAME = os.environ["ADMIN_USERNAME"]
ADMIN_PASSWORD = os.environ["ADMIN_PASSWORD"]

#Veritabanı Ayarı
DB_CONFIG = {
    "host": os.environ.get("DB_HOST", "localhost"),
    "port": int(os.environ.get("DB_PORT", "5432")),
    "dbname": os.environ.get("DB_NAME", "duygu_analizi"),
    "user": os.environ.get("DB_USER", "postgres"),
    "password": os.environ["DB_PASSWORD"],
}

#Veritabanı Fonksiyonları
def get_db(): #her seferinde yeni bağlantı
    conn = psycopg2.connect(**DB_CONFIG)
    return conn


def init_db(): #tabloyu oluştur (yoksa)
    conn = get_db()
    cur = conn.cursor()
    cur.execute("""
        CREATE TABLE IF NOT EXISTS analyses (
            id SERIAL PRIMARY KEY, 
            text TEXT NOT NULL, 
            prediction TEXT NOT NULL, 
            confidence REAL NOT NULL, 
            pozitif_prob REAL NOT NULL, 
            notr_prob REAL NOT NULL, 
            negatif_prob REAL NOT NULL, 
            created_at TIMESTAMP NOT NULL DEFAULT NOW()
        )
    """)
    conn.commit()
    cur.close()
    conn.close()


init_db()


#Metin Doğrulama
def validate_text(text: str):
    """Metnin Türkçe ve anlamlı olup olmadığını kontrol eder."""
    import re
    text = text.strip() 

    # Çok kısa
    if len(text) < 3:
        raise HTTPException(status_code=400, detail="Metin çok kısa. Lütfen daha uzun bir metin girin.")

    # En az 2 Türkçe/Latin harf olmalı
    harfler = re.findall(r'[a-zA-ZğüşıöçĞÜŞİÖÇ]', text)
    if len(harfler) < 2:
        raise HTTPException(status_code=400, detail="Geçersiz metin. Lütfen Türkçe bir metin girin.")


    # Yabancı alfabe kontrolü (Arapça, Çince, Kiril, Japonca vs.)
    yabanci = re.findall(r'[؀-ۿ一-鿿Ѐ-ӿ぀-ヿ]', text)
    if len(yabanci) > 2:
        raise HTTPException(status_code=400, detail="Yabancı dil tespit edildi. Lütfen Türkçe metin girin.")

#Veri Formatları
class TextRequest(BaseModel): #tahmin
    text: str


class BulkRequest(BaseModel): #toplu analiz
    texts: list[str]


class LoginRequest(BaseModel): #login
    username: str
    password: str

#Kontrol Endpoint
@app.get("/")
def home():
    return {"message": "Türkçe Duygu Analizi API çalışıyor."}
#localhost:8000 (tarayıcı)


#Giriş Endpoint
@app.post("/login")
def login(request: LoginRequest):
    if request.username != ADMIN_USERNAME or request.password != ADMIN_PASSWORD:
        raise HTTPException(status_code=401, detail="Kullanıcı adı veya şifre hatalı.")
    return {"success": True}

#Tek Cümle Analizi
@app.post("/predict")
def predict_sentiment(request: TextRequest):
    text = request.text
    validate_text(text)
    baslangic = time.time()  # Süre ölçümü başlat
#Modelin çalışması
    inputs = tokenizer(
        text, return_tensors="pt", #pyTorch formatı
        truncation=True, #128 den uzunsa kes
        padding=True, max_length=128
    )
    with torch.no_grad():
        outputs = model(**inputs) #cümleyi modelden geçir
        probs = F.softmax(outputs.logits, dim=1) #ham puanları olasılığa çevir
        predicted_class = torch.argmax(probs, dim=1).item() #En yüksek olasılığı seç
        confidence = probs[0][predicted_class].item() #en yüksek olasılık (güven)
#sonuç hazırla
    sure_ms = round((time.time() - baslangic) * 1000, 2)  # Milisaniye
    prediction = id2label[predicted_class]
    probabilities = {id2label[i]: round(probs[0][i].item(), 4) for i in range(3)}

    #PostgreSQL kayıt
    conn = get_db()
    cur = conn.cursor()
    cur.execute(
        """INSERT INTO analyses
           (text, prediction, confidence, pozitif_prob, notr_prob, negatif_prob, created_at)
           VALUES (%s, %s, %s, %s, %s, %s, %s)""",
        (
            text,
            prediction,
            round(confidence, 4),
            probabilities["pozitif"],
            probabilities["nötr"],
            probabilities["negatif"],
            datetime.now(),
        ),
    )
    conn.commit()
    cur.close()
    conn.close()

    return {
        "text": text,
        "prediction": prediction,
        "confidence": round(confidence, 4),
        "probabilities": probabilities,
        "inference_ms": sure_ms,
    }

#Toplu Analiz
@app.post("/predict-bulk")
def predict_bulk(request: BulkRequest):
    if len(request.texts) > 100:
        raise HTTPException(status_code=400, detail="En fazla 100 cümle gönderilebilir.")

    results = []
    conn = get_db()
    cur = conn.cursor()

    for text in request.texts: 
        text = text.strip()
        if not text:
            continue #boş satır atla
        try:
            validate_text(text)
        except HTTPException:
            continue  # Geçersiz cümleleri atla, diğerlerine devam et

        baslangic = time.time()
        inputs = tokenizer(
            text,
            return_tensors="pt", 
            truncation=True, 
            padding=True, 
            max_length=128
        )
        with torch.no_grad():
            outputs = model(**inputs)
            probs = F.softmax(outputs.logits, dim=1)
            predicted_class = torch.argmax(probs, dim=1).item()
            confidence = probs[0][predicted_class].item()

        sure_ms = round((time.time() - baslangic) * 1000, 2)
        prediction = id2label[predicted_class]
        probabilities = {id2label[i]: round(probs[0][i].item(), 4) for i in range(3)}

        cur.execute(
            """INSERT INTO analyses
               (text, prediction, confidence, pozitif_prob, notr_prob, negatif_prob, created_at)
               VALUES (%s, %s, %s, %s, %s, %s, %s)""",
            (
                text,
                prediction,
                round(confidence, 4),
                probabilities["pozitif"],
                probabilities["nötr"],
                probabilities["negatif"],
                datetime.now(),
            ),
        )

        results.append({
            "text": text,
            "prediction": prediction,
            "confidence": round(confidence, 4),
            "probabilities": probabilities,
            "inference_ms": sure_ms,
        })

    conn.commit() #veri tabanına kaydet
    cur.close()
    conn.close()

    return {
        "toplam": len(results),
        "sonuclar": results,
    }


#Geçmiş Listesi
@app.get("/history")
def get_history(limit: int = 100):
    conn = get_db()
    cur = conn.cursor(cursor_factory=psycopg2.extras.RealDictCursor)
    cur.execute(
        "SELECT * FROM analyses ORDER BY created_at DESC LIMIT %s", (limit,)
    )
    rows = cur.fetchall()
    cur.close()
    conn.close()
    result = []
    for row in rows:
        r = dict(row)
        r["created_at"] = r["created_at"].isoformat()
        result.append(r)
    return result

#İstatistikler
@app.get("/stats")
def get_stats():
    conn = get_db()
    cur = conn.cursor()

    cur.execute("SELECT COUNT(*) FROM analyses")
    total = cur.fetchone()[0]

    cur.execute("SELECT COUNT(*) FROM analyses WHERE prediction = 'pozitif'")
    pozitif = cur.fetchone()[0]

    cur.execute("SELECT COUNT(*) FROM analyses WHERE prediction = 'negatif'")
    negatif = cur.fetchone()[0]

    cur.execute("SELECT COUNT(*) FROM analyses WHERE prediction = 'nötr'")
    notr = cur.fetchone()[0]

    daily = []
    for i in range(6, -1, -1):
        day = datetime.now() - timedelta(days=i)
        start = day.replace(hour=0, minute=0, second=0, microsecond=0)
        end = day.replace(hour=23, minute=59, second=59, microsecond=999999)

        cur.execute(
            "SELECT COUNT(*) FROM analyses WHERE created_at BETWEEN %s AND %s",
            (start, end),
        )
        count = cur.fetchone()[0]

        cur.execute(
            "SELECT COUNT(*) FROM analyses WHERE created_at BETWEEN %s AND %s AND prediction = 'pozitif'",
            (start, end),
        )
        pos = cur.fetchone()[0]

        cur.execute(
            "SELECT COUNT(*) FROM analyses WHERE created_at BETWEEN %s AND %s AND prediction = 'negatif'",
            (start, end),
        )
        neg = cur.fetchone()[0]

        cur.execute(
            "SELECT COUNT(*) FROM analyses WHERE created_at BETWEEN %s AND %s AND prediction = 'nötr'",
            (start, end),
        )
        neu = cur.fetchone()[0]

        daily.append({
            "date": day.strftime("%d/%m"),
            "total": count,
            "pozitif": pos,
            "negatif": neg,
            "notr": neu,
        })

    cur.close()
    conn.close()

    return {
        "total": total,
        "pozitif": pozitif,
        "negatif": negatif,
        "notr": notr,
        "pozitif_pct": round(pozitif / total * 100, 1) if total > 0 else 0,
        "negatif_pct": round(negatif / total * 100, 1) if total > 0 else 0,
        "notr_pct": round(notr / total * 100, 1) if total > 0 else 0,
        "daily": daily,
    }




