# AI Workspace: Food Dataset Fine-Tuning Framework

Framework komprehensif untuk menyiapkan dataset nutrisi makanan dengan strategi anti-overfitting, anti-catastrophic forgetting, dan menjaga konsistensi untuk fine-tuning model Gemini.

## 📂 Struktur Folder

```
ai_workspace/
├── dataset/              # Dataset sumber (CSV, JSONL)
│   ├── nutrition.csv       # 1347 records dengan kolom: id, calories, proteins, fat, carbohydrate, name, image
│   ├── nilai-gizi.csv      # 1653 records dengan data nutrisi lokal Indonesia
│   └── diabetes.csv        # 768 records dengan data kesehatan spesifik
├── scripts/              # Python scripts untuk pipeline fine-tuning
│   ├── finetune_food_dataset.py      # Main pipeline: data preparation & augmentation
│   ├── validate_dataset.py           # QA framework: quality assurance & validation
│   └── continual_learning_setup.py   # CL setup: anti-forgetting configuration
├── finetuned_datasets/   # Output: prepared datasets (train/val/test splits)
│   ├── train.jsonl
│   ├── validation.jsonl
│   └── test.jsonl
├── continual_learning/   # Output: continual learning configuration
│   └── continual_learning_config.json
├── reports/              # Output: comprehensive documentation
│   ├── FINETUNING_REPORT.md
│   ├── VALIDATION_REPORT.md
│   └── CONTINUAL_LEARNING_GUIDE.md
└── README.md            # This file
```

## 🎯 Ikhtisar Framework

Framework ini dirancang untuk mengatasi 3 masalah utama dalam machine learning:

### 1. **Overfitting** - Model menghafal data training
**Strategi Pencegahan:**
- **Data Augmentation**: Menskalakan potongan (0.8-1.2x), menambah noise (5-15%)
- **Class Balancing**: Setiap kategori kalori memiliki jumlah sampel minimal yang sama
- **Stratified Splitting**: Train/Val/Test split mempertahankan distribusi 80/10/10

### 2. **Catastrophic Forgetting** - Model lupa tugas sebelumnya saat belajar tugas baru
**Strategi Pencegahan:**
- **Replay Buffer**: Menyimpan 20 sampel dari setiap tugas sebelumnya untuk rehearsal (30-50% dari batch)
- **Elastic Weight Consolidation (EWC)**: Melindungi bobot penting dengan λ=0.4
- **Knowledge Distillation**: Transfer pengetahuan dari model lama ke model baru (T=3.0, α=0.5)

### 3. **Inkonsistensi** - Model memberikan jawaban berbeda untuk input yang sama
**Strategi Pencegahan:**
- **Deterministic Splitting**: Seed tetap (42) untuk reproducibility
- **Stratified Distribution**: Setiap split memiliki proporsi kategori identik
- **Consistent Augmentation**: Semua augmentasi menggunakan parameter yang sama
- **Validation Checks**: Verifikasi zero data leakage dan distribution consistency

## 🚀 Cara Menggunakan Framework

### Step 1: Jalankan Data Preparation & Augmentation

```bash
python scripts/finetune_food_dataset.py
```

**Output yang dihasilkan:**
- `finetuned_datasets/train.jsonl` (80% data, ~3000 records)
- `finetuned_datasets/validation.jsonl` (10% data, ~377 records)
- `finetuned_datasets/test.jsonl` (10% data, ~377 records)
- `finetuned_datasets/training_config.json` (hyperparameter settings)
- `reports/FINETUNING_REPORT.md` (dokumentasi strategi)

**Apa yang dilakukan script:**
1. Load ketiga CSV datasets (nutrition.csv, nilai-gizi.csv, diabetes.csv)
2. Analisis distribusi kalori dan kategori makanan
3. Buat balanced training set dengan kategori yang seimbang
4. Augmentasi data dengan portion scaling dan noise injection (20-30% peningkatan)
5. Buat stratified splits (mempertahankan distribusi per kategori)
6. Convert ke JSONL format sesuai standar Gemini API
7. Generate comprehensive report

### Step 2: Validasi Kualitas Dataset

```bash
python scripts/validate_dataset.py
```

**Output yang dihasilkan:**
- `reports/VALIDATION_REPORT.md` (hasil QA dengan pass/fail indicators)

**Checks yang dilakukan:**
- ✓ Tidak ada data leakage (train/val/test 100% terpisah)
- ✓ Distribution consistency (varians <10% antar split)
- ✓ Augmentation quality (rasio 20-50%, tidak terlalu banyak)
- ✓ Outlier detection menggunakan IQR method (<5% outliers)
- ✓ Class balance verification (ratio <2x antar kategori)
- ✓ Reproducibility checks (seed konsisten)

### Step 3: Setup Continual Learning (Opsional)

```bash
python scripts/continual_learning_setup.py
```

**Output yang dihasilkan:**
- `continual_learning/continual_learning_config.json` (konfigurasi training)
- `reports/CONTINUAL_LEARNING_GUIDE.md` (panduan training step-by-step)

**Konfigurasi yang dibuat:**
- Task sequences: 3 tugas (Low/Medium/High Calorie)
- Replay buffer: 20 sampel per tugas untuk rehearsal
- EWC setup: Melindungi bobot penting (λ=0.4)
- Knowledge distillation: Transfer pengetahuan (T=3.0, α=0.5)
- Progressive schedule: Learning rate decay 0.9x per epoch

## 📊 Dataset Statistics

| Dataset | Records | Columns | Key Fields |
|---------|---------|---------|-----------|
| nutrition.csv | 1,347 | 7 | id, calories, proteins, fat, carbohydrate, name, image |
| nilai-gizi.csv | 1,653 | 8+ | name, manufacturer, serving_size, nutritional values |
| diabetes.csv | 768 | 10+ | health metrics, food type, diabetes indicators |
| **Total** | **3,768** | - | - |

**Setelah augmentation:**
- Expected: 4,500-4,900 records (20-30% increase)
- Training set: ~3,600 records (80%)
- Validation set: ~450 records (10%)
- Test set: ~450 records (10%)

## 🔧 Konfigurasi & Hyperparameter

Lihat file masing-masing script untuk customisasi:

### finetune_food_dataset.py
```python
# Data augmentation parameters
PORTION_SCALE_RANGE = (0.8, 1.2)      # Scale potongan makanan
NOISE_PERCENTAGE_RANGE = (0.05, 0.15) # Noise variation (5-15%)

# Class balancing
MIN_SAMPLES_PER_CATEGORY = 100        # Minimum samples per kategori

# Stratified splits
TRAIN_RATIO = 0.80
VAL_RATIO = 0.10
TEST_RATIO = 0.10
RANDOM_SEED = 42                      # Untuk reproducibility
```

### continual_learning_setup.py
```python
# Task configuration
NUM_TASKS = 3                          # Low/Medium/High calorie tasks
SAMPLES_PER_TASK = 20                  # Replay buffer size

# EWC configuration
EWC_LAMBDA = 0.4                       # Weight importance protection

# Knowledge distillation
DISTILLATION_TEMP = 3.0                # Temperature
DISTILLATION_ALPHA = 0.5               # KD weight

# Progressive training
INITIAL_LR = 0.001
LR_DECAY = 0.9                         # Per epoch

# Batch sizes
INITIAL_BATCH_SIZE = 32
PROGRESSIVE_BATCH_SIZES = [32, 48, 64] # Per phase
```

## 📖 Output Documentation

Setelah menjalankan scripts, buka file documentation berikut:

1. **FINETUNING_REPORT.md** - Penjelasan lengkap tentang:
   - Data loading and analysis
   - Augmentation strategies
   - Class balancing approach
   - Stratified splitting methodology
   - JSONL format details

2. **VALIDATION_REPORT.md** - QA verification report dengan:
   - Data leakage checks
   - Distribution consistency metrics
   - Augmentation quality metrics
   - Outlier analysis
   - Class balance statistics

3. **CONTINUAL_LEARNING_GUIDE.md** - Step-by-step training guide untuk:
   - Phase 1: Learn Task 1 (Low Calorie)
   - Phase 2: Learn Task 2 + Replay Task 1
   - Phase 3: Learn Task 3 + Replay Tasks 1&2
   - Evaluation metrics per phase

## 🤖 Integrasi dengan Gemini API

### Step 1: Upload ke Google AI Studio
1. Buka [Google AI Studio](https://aistudio.google.com/)
2. Klik **"Create new tuned model"**
3. Upload `finetuned_datasets/train.jsonl`
4. Klik **Start tuning** (prosesnya butuh beberapa jam)

### Step 2: Gunakan Model di Flutter
Setelah tuning selesai, Anda akan mendapat Model ID (misal: `tunedModels/nubi-food-xyz`).

Update di `food_scan_screen.dart`:
```dart
final model = GenerativeModel(
  model: 'tunedModels/nubi-food-xyz', // Ganti dengan ID Anda
  apiKey: 'API_KEY_ANDA',
);
```

## ⚠️ Troubleshooting

### Error: "ModuleNotFoundError: No module named 'pandas'"
```bash
pip install pandas numpy scikit-learn
```

### Error: "No such file or directory: 'dataset/nutrition.csv'"
Pastikan CSV files ada di folder `dataset/` dan nama file sesuai persis.

### Output JSONL kosong/tidak terdapat di finetuned_datasets/
Cek apakah folder `finetuned_datasets/` sudah dibuat:
```bash
mkdir finetuned_datasets
```

## 📚 Referensi Teknis

- **Stratified Splitting**: sklearn.model_selection.train_test_split dengan stratify parameter
- **Outlier Detection**: IQR method (Q1 - 1.5*IQR, Q3 + 1.5*IQR)
- **Data Augmentation**: Portion scaling + Gaussian noise
- **Gem ini Fine-tuning Format**: JSONL dengan struktur `{"input": "...", "output": "..."}`

---

**Version**: 1.0  
**Last Updated**: 2024  
**Maintainer**: Nubi AI Team
