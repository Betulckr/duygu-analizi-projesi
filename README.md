# Türkçe Duygu Analizi Sistemi

BERTurk tabanlı, Türkçe metinler üzerinde duygu analizi (pozitif / negatif / nötr) yapan uçtan uca bir sistem. FastAPI backend, Flutter arayüz ve PostgreSQL veritabanı içerir.

## Mimari

- **backend/** — FastAPI REST API, ince ayar (fine-tuning) yapılmış BERTurk modeli ile tahmin
- **flutter_app/** — Kullanıcı arayüzü (Flutter)
- **Database/** — PostgreSQL şema/sorgu dosyaları
- **model_training/** — Modelin eğitildiği Jupyter notebook
- **rapor/** — Proje raporu (PDF)

## Veri Seti ve Atıf

Model, [TRSAv1 (Turkish Sentiment Analysis v1)](https://huggingface.co/datasets/maydogan/Turkish_SentimentAnalysis_TRSAv1) veri seti ve Türkçe Wikipedia'dan alınan nötr örneklerle eğitilmiştir. TRSAv1 veri seti bu projeye ait değildir; Hugging Face Hub üzerinden orijinal kaynağından yüklenmiştir. Veri setinin kullanım koşulları için orijinal kaynağa bakınız.

## Model

Temel model: [dbmdz/bert-base-turkish-cased (BERTurk)](https://huggingface.co/dbmdz/bert-base-turkish-cased), TRSAv1 + Wikipedia verisiyle 3 sınıflı (pozitif/negatif/nötr) duygu sınıflandırması için ince ayar yapılmıştır. Eğitim süreci `model_training/ProjeVeriseti.ipynb` içinde yer almaktadır.

Eğitilmiş model dosyası (~420 MB) boyut nedeniyle bu repoya dahil edilmemiştir. Modeli yeniden eğitmek için notebook'u çalıştırabilirsiniz.

## Kurulum

### Backend

```bash
cd backend
python -m venv venv
venv\Scripts\activate        # Windows
pip install -r requirements.txt
cp .env.example .env         # .env dosyasını kendi bilgilerinle doldur
uvicorn main:app --reload
```

Eğitilmiş modeli `backend/saved_berturk_trsav1_model/` klasörüne yerleştirmen gerekir.

### Flutter Uygulaması

```bash
cd flutter_app
flutter pub get
flutter run
```

## Ortam Değişkenleri

`backend/.env.example` dosyasına bakınız. Gerekli değişkenler: `ADMIN_USERNAME`, `ADMIN_PASSWORD`, `DB_HOST`, `DB_PORT`, `DB_NAME`, `DB_USER`, `DB_PASSWORD`.
