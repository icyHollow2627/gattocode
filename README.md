<h1 align="center">GattoCode</h1>

<p align="center">
  <img src="assets/logo.png" alt="GattoCode Logo" width="200">
</p>

<p align="center">
  A Hybrid Academic Information Assistant
  with Local Search and AI Integration
</p>

<p align="center">
  <a href="#english-versin">English version</a> |
  <a href="#indo-version">Indo version</a>
</p>


# English Version
## 1. OVERVIEW
**GattoCode** is a **Bash-based academic information assistant designed to run in a Linux terminal environment**.

It combines a local information retrieval system with optional AI integration to provide conversational access to academic and university-related information from **Meowford University (MU)**.

The application uses Bash as its primary programming language and AWK-based search engines to process user queries, retrieve relevant information, and generate responses. An optional AI-powered mode, integrated through the Groq API, provides more flexible response generation using retrieved database information as context.

GattoCode follows a modular architecture that separates the terminal interface, application logic, search engines, knowledge base, and data generation utilities.

**Note: Meowford University and its datasets are fictional/sample content created for project demonstration. The information is not intended to represent official records of a real university**.

## 2. FEATURES
- **Interactive Terminal Interface** — A menu-driven terminal interface with keyboard navigation.
- **Local Information Retrieval** — Searches academic information using locally stored databases without requiring an external AI service.
- **Structured Data Search** — Retrieves information from CSV-based academic datasets, including study programs, student statistics, tuition fees, lecturers, curricula, schedules, and other university information.
- **FAQ Search Engine** — Searches text-based knowledge sources using keyword matching, synonym handling, query normalization, and typo tolerance.
- **Standard Mode** — Generates responses directly from local database retrieval results.
- **Pro Mode (AI Integration)** — Uses the Groq API to generate conversational responses based on retrieved database context.
- **Source References** — Provides database references for retrieved answers.
- **Conversation History** — Stores previous conversations locally.
- **Multi-Intent Query Processing** — Supports questions containing multiple independent information requests.
- **Database Integrity Check** — Checks required database files and performs consistency checks through the command-line interface.
- **Sample Data Generator** — Generates, enriches, and validates sample academic datasets.
- **Terminal Graphics** — Displays logos and visual assets using Chafa when available. 

## 3. TECHNOLOGY STACK

| Technology | Purpose |
|---|---|
| GNU Bash | Primary programming language and application orchestration |
| AWK | Local FAQ and structured-data search engines |
| Groq API | Optional AI-powered response generation |
| cURL | HTTP communication with the Groq API |
| jq | JSON processing and API payload management |
| Chafa | Rendering images inside the terminal |
| CSV | Structured academic datasets |
| TXT | FAQ and text-based knowledge sources |
| JSON | Structured data and API responses |
| TSV | Local conversation history |
| GNU/Linux Utilities | Text processing, terminal control, and system operations |

### Core Technologies

- **Bash** handles application flow, user interaction, configuration, and integration between components.
- **AWK** powers the local retrieval engines, separating FAQ matching from structured academic data processing.
- **Groq API** provides optional AI-assisted response generation. It is not required for Standard Mode.
- **Chafa** enhances terminal presentation by rendering image assets as terminal graphics.

---

## 4. ARCHITECTURE

GattoCode uses a modular architecture that separates the user interface, application logic, data retrieval, and database management.

Each component has a specific responsibility and communicates with other components through Bash scripts, environment variables, and command-line execution.

### 4.1 Architecture Overview

The main application architecture consists of the following layers:

| Layer | Component | Responsibility |
|---|---|---|
| Presentation Layer | `gattocode.sh` | Handles the terminal interface and user interaction |
| Application Layer | `gattocode_core.sh` | Controls application logic and coordinates processing |
| Retrieval Layer | `data_engine.awk` | Searches structured academic datasets |
| Retrieval Layer | `faq_engine.awk` | Searches text-based FAQ sources |
| Knowledge Base | `Meowford_University/DATABASE/` | Stores academic and university-related information |
| Data Generation Layer | `meowford_generator/` | Generates, enriches, and validates sample datasets |
| External AI Layer | Groq API | Provides optional AI-assisted response generation |

### 4.2 Application Architecture

The following diagram illustrates how the main components interact:

```text
                 USER
                   |
                   v
          +------------------+
          |   gattocode.sh   |
          |  Terminal UI     |
          +------------------+
                   |
                   | source
                   v
          +----------------------+
          |  gattocode_core.sh   |
          |  Application Logic   |
          +----------------------+
                   |
                   v
          +----------------------+
          |   Query Processing   |
          +----------------------+
                   |
          +--------+--------+
          |                 |
          v                 v
 +----------------+  +----------------+
 | data_engine.awk|  | faq_engine.awk |
 | Structured     |  | FAQ Search     |
 | Data Search    |  | Engine         |
 +----------------+  +----------------+
          |                 |
          v                 v
 +----------------+  +----------------+
 | CSV Datasets   |  | TXT Knowledge  |
 |                |  | Sources        |
 +----------------+  +----------------+
          |                 |
          +--------+--------+
                   |
                   v
          +----------------------+
          |   Response Handling  |
          +----------------------+
                   |
             +-----+-----+
             |           |
             v           v
        Standard       Pro Mode
          Mode            |
             |            v
             |       +------------+
             |       |  Groq API  |
             |       +------------+
             |            |
             +-----+------+
                   |
                   v
          +----------------------+
          |   Terminal Output    |
          +----------------------+
                   |
                   v
          +----------------------+
          | Conversation History |
          +----------------------+
```

### 4.3 Data Generation Architecture

GattoCode also includes a separate data preparation pipeline.

```text
+---------------------+
|  generate_data.sh   |
| Generate Sample Data|
+---------------------+
          |
          v
+---------------------+
|  enrich_database.sh |
| Enrich Academic Data|
+---------------------+
          |
          v
+---------------------+
|   verify_data.sh    |
| Validate Data       |
+---------------------+
          |
          v
+---------------------+
| University Database |
| Generated Datasets  |
+---------------------+
          |
          v
+---------------------+
|    GattoCode Core   |
+---------------------+
```

The data generation pipeline is independent of the chatbot's runtime process. It prepares and validates datasets that are subsequently consumed by the retrieval engines.

---

## 5. DIRECTORY STRUCTURE

The project is organized into several directories, each responsible for a different part of the application.

```text
gattocode/
│
├── README.md
├── gattocode.sh
├── gattocode_prototype.sh
│
├── bot_data/
│   ├── gattocode_core.sh
│   ├── data_engine.awk
│   ├── faq_engine.awk
│   ├── kamus_sinonim.txt
│   └── percakapan.txt
│
├── Meowford_University/
│   ├── AUDIT_KELENGKAPAN_MATA_KULIAH.txt
│   │
│   └── DATABASE/
│       ├── DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv
│       ├── STATISTIK_MAHASISWA_DAN_PRODI.csv
│       ├── TARIF_SPP_SEMUA_PROGRAM_STUDI.csv
│       ├── DOSEN_PER_PRODI.csv
│       ├── KURIKULUM_MATA_KULIAH_PER_PRODI.csv
│       ├── JADWAL_KULIAH_PER_PRODI_PER_SEMESTER.csv
│       ├── UKM_MEOWFORD.txt
│       ├── FAQ KRS.txt
│       ├── FAQ beasiswa.txt
│       └── ...
│
├── meowford_generator/
│   ├── generate_data.sh
│   ├── enrich_database.sh
│   ├── verify_data.sh
│   ├── rekap_statistik.sh
│   ├── sinkronkan_database.sh
│   ├── test_reproducibility.sh
│   ├── katalog_topik_prodi.txt
│   │
│   └── data/
│       ├── prodi.txt
│       ├── matakuliah.txt
│       ├── mahasiswa.txt
│       ├── nilai.txt
│       └── ips.txt
│
├── assets/
│   └── logo.png
│
├── bg/
│   └── menu.gif
│
├── history/
│   └── chat.tsv
│
├── tests/
│   ├── uji_faq.sh
│   ├── kasus_pertanyaan.txt
│   └── kasus_data.txt
│
└── .gitignore
```

### 5.1 Main Application

| File | Description |
|---|---|
| `gattocode.sh` | Main application launcher. Handles the terminal interface, menu navigation, user interaction, and response display. |
| `gattocode_prototype.sh` | Prototype version of the application that shares the same core processing logic. |

### 5.2 Bot Data

The `bot_data/` directory contains the chatbot's core components.

| File | Description |
|---|---|
| `gattocode_core.sh` | Central application logic, database configuration, query routing, response handling, and Groq API integration. |
| `data_engine.awk` | Processes and searches structured academic data stored in CSV files. |
| `faq_engine.awk` | Performs keyword-based retrieval from text-based FAQ sources. |
| `kamus_sinonim.txt` | Contains synonym mappings used during query normalization. |
| `percakapan.txt` | Provides additional conversational and FAQ reference data. |

### 5.3 Meowford University Database

The `Meowford_University/DATABASE/` directory contains the knowledge base used by GattoCode.

It includes structured datasets and text-based information covering:

- University and faculty profiles.
- Study programs and academic statistics.
- Student records and academic status.
- Tuition fees and other academic costs.
- Lecturer information and academic responsibilities.
- Course curricula and class schedules.
- Admission pathways and enrollment quotas.
- Academic calendars.
- Scholarships and academic services.
- Student organizations and extracurricular activities.
- Academic administration and university contacts.

The database uses CSV and TXT formats to organize information according to its purpose.

`AUDIT_KELENGKAPAN_MATA_KULIAH.txt` is a supporting audit report located outside the runtime database directory.

### 5.4 Meowford Generator

The `meowford_generator/` directory contains utilities for generating, enriching, and validating academic datasets.

| File | Description |
|---|---|
| `generate_data.sh` | Generates sample student, course, grade, and academic datasets. |
| `enrich_database.sh` | Generates additional academic datasets and enriches existing database records. |
| `verify_data.sh` | Validates dataset structure and consistency. |
| `rekap_statistik.sh` | Produces statistical summaries from generated datasets. |
| `sinkronkan_database.sh` | Coordinates the complete data generation, enrichment, and verification pipeline. |
| `test_reproducibility.sh` | Tests the reproducibility of the data generation process. |
| `katalog_topik_prodi.txt` | Provides reference topics for study programs during data enrichment. |

**Note:** The `meowford_generator/data/` directory is excluded by `.gitignore`. Its contents must be generated locally after cloning the repository.

### 5.5 Assets, History, and Tests

| Directory | Description |
|---|---|
| `assets/` | Stores application logos and visual assets. |
| `bg/` | Contains background images used by the terminal presentation. |
| `history/` | Stores local conversation history in TSV format. |
| `tests/` | Contains automated FAQ and structured-data test scripts and test cases. |

---

## 6. HOW IT WORKS

GattoCode processes user questions through a local information retrieval pipeline.

Instead of relying entirely on an external AI model, the application searches its local knowledge base to retrieve relevant information.

### 6.1 Query Processing Flow

The general query processing sequence is as follows:

1. **User Input**

   The user enters a question through the interactive terminal interface provided by `gattocode.sh`.

2. **Core Processing**

   The input is passed to `gattocode_core.sh`, which coordinates the application's processing logic.

3. **Query Routing**

   The core engine determines which retrieval source should handle the question.

4. **Data Retrieval**

   Depending on the query, the system uses `data_engine.awk` or `faq_engine.awk` to search the relevant database files.

5. **Response Processing**

   Retrieved information is processed and passed to the selected response mode.

6. **Response Display**

   GattoCode displays the generated response in the terminal.

7. **Conversation Storage**

   The conversation is saved locally in `history/chat.tsv`.

### 6.2 Local Information Retrieval

GattoCode uses two primary retrieval engines.

**A. Structured Data Engine**

`data_engine.awk` handles queries that require structured academic information.

It reads CSV files and searches their records using column headers and matching conditions.

Examples of supported information include:

- Study program directories.
- Student statistics.
- Tuition fees.
- Lecturer information.
- Course curricula.
- Class schedules.
- Academic contacts.
- Admission quotas.

**B. FAQ Search Engine**

`faq_engine.awk` handles questions based on text-based knowledge sources.

Its retrieval process includes:

- Query normalization.
- Case normalization.
- Synonym and abbreviation handling.
- Word-form normalization.
- Typo correction using edit distance.
- Keyword weighting and relevance scoring.
- Multiple-question detection.
- Relevant question suggestions when an exact answer cannot be determined.

### 6.3 Retrieval Priority and Routing

The core engine determines the appropriate search path.

For general structured-data queries, the Data Engine is searched first. If it does not produce a usable result, the FAQ Engine is used as a fallback.

Certain query categories, including UKM, PKKMB, and student organizations, are routed directly to their designated FAQ sources.

This routing helps ensure that questions are answered using the appropriate knowledge sources.

### 6.4 Response Modes

GattoCode provides two response modes.

| Feature | Standard Mode | Pro Mode |
|---|---|---|
| Local database retrieval | Yes | Yes |
| External AI integration | No | Yes |
| Response generation | Local retrieval results | Groq AI |
| API key required | No | Yes |
| Internet connection | Not required for local retrieval | Required |

**Standard Mode**

Standard Mode returns answers directly from the local retrieval engines.

It does not require an external AI service or API key.

**Pro Mode**

Pro Mode integrates the Groq API to generate more flexible conversational responses.

The application retrieves relevant database information first, then provides the retrieved information as context to the AI model.

This approach allows the AI model to formulate responses based on the project's local knowledge base.

Pro Mode requires a valid Groq API key, cURL, jq, and an internet connection.

### 6.5 Conversation History

GattoCode stores conversations locally in:

```text
history/chat.tsv
```

Each record contains:

- Conversation timestamp.
- User question.
- GattoCode response.

The history can be accessed through the application's menu.

---

## 7. REQUIREMENTS

Before installing GattoCode, make sure the following requirements are available.

### 7.1 Operating Environment

- A GNU/Linux environment.
- Ubuntu is the recommended environment.
- Windows Subsystem for Linux (WSL) with Ubuntu can also be used.

### 7.2 Required Dependencies

| Dependency | Requirement | Purpose |
|---|---|---|
| Bash | Version 4.3 or newer | Main application runtime |
| AWK | POSIX-compatible implementation | Search and data processing |
| GNU Coreutils | Required | File and text utilities |
| sed | Required | Text processing |
| tput | Required | Terminal control |
| Chafa | Optional | Terminal image rendering |
| cURL | Pro Mode | HTTP requests to Groq API |
| jq | Pro Mode | JSON processing |
| Git | Installation from repository | Repository cloning |

Chafa is optional for chatbot functionality. Without it, GattoCode can still run, but terminal image rendering will be unavailable.

cURL and jq are only required when using Pro Mode.

---

## 8. INSTALLATION

Follow these steps to install and run GattoCode on Ubuntu Linux.

### 8.1 Install System Dependencies

Update the package list:

```bash
sudo apt update
```

Install the required packages:

```bash
sudo apt install -y \
    bash \
    gawk \
    coreutils \
    sed \
    grep \
    util-linux \
    ncurses-bin \
    git
```

Install Chafa for terminal graphics:

```bash
sudo apt install -y chafa
```

For Pro Mode, install cURL and jq:

```bash
sudo apt install -y curl jq
```

### 8.2 Clone the Repository

After the project has been published to GitHub, clone the repository:

```bash
git clone https://github.com/icyHollow2627/gattocode.git
```

Replace `YOUR_USERNAME` and `YOUR_REPOSITORY` with the actual GitHub account and repository name.

Navigate to the project directory:

```bash
cd YOUR_REPOSITORY
```

### 8.3 Generate the Sample Datasets

GattoCode requires generated datasets inside:

```text
meowford_generator/data/
```

This directory is excluded from Git through `.gitignore`.

After cloning the repository, run the database synchronization script:

```bash
bash meowford_generator/sinkronkan_database.sh
```

By default, the script:

1. Generates 50,000 sample student records using seed `42`.
2. Enriches the university database.
3. Verifies generated datasets.
4. Checks required application database files.
5. Runs FAQ and data retrieval tests.

The script can also accept custom arguments:

```bash
bash meowford_generator/sinkronkan_database.sh 50000 42
```

The first argument specifies the number of sample students, while the second argument specifies the random seed.

### 8.4 Check Database Availability

Run the database verification command:

```bash
bash gattocode.sh --cek-db
```

This command checks required database files and performs consistency checks.

### 8.5 Make the Main Script Executable

```bash
chmod +x gattocode.sh
```

GattoCode is now ready to run.

---

## 9. CONFIGURATION

### 9.1 Groq API Configuration

Pro Mode requires a valid Groq API key.

Create the application configuration directory:

```bash
mkdir -p ~/.config/gattocode
```

Create the environment file:

```bash
nano ~/.config/gattocode/groq.env
```

Add the following configuration:

```bash
export GROQ_API_KEY="YOUR_GROQ_API_KEY"
```

Replace `YOUR_GROQ_API_KEY` with your actual API key.

Save the file and restrict its permissions:

```bash
chmod 600 ~/.config/gattocode/groq.env
```

The application loads this configuration when Pro Mode is activated.

**Security Notice:** Never commit your Groq API key or `groq.env` configuration file to a public repository.

### 9.2 Terminal Customization

GattoCode uses Chafa to render its logo and visual assets inside the terminal.

The application supports environment variables for adjusting logo rendering:

| Variable | Description | Default |
|---|---|---|
| `FONT_RATIO` | Controls image character aspect ratio | `0.40` |
| `LOGO_SIZE` | Controls logo display dimensions | `27x18` |
| `TYPE_DELAY` | Controls terminal typing animation speed | `0.025` |

Example:

```bash
FONT_RATIO=0.40 LOGO_SIZE=27x18 ./gattocode.sh
```

Additional visual customization, such as background images, font selection, transparency, and tab colors, depends on the terminal emulator.

Windows Terminal users can optionally create a dedicated GattoCode profile through `settings.json`.

This customization is not required to run GattoCode on Linux.

---

## 10. USAGE

### 10.1 Start GattoCode

From the project directory, run:

```bash
./gattocode.sh
```

Alternatively:

```bash
bash gattocode.sh
```

The application will display the main menu.

### 10.2 Main Menu Navigation

The main menu provides the following options:

| Menu | Description |
|---|---|
| Room Chat | Opens the interactive chatbot session |
| History Chat | Displays previously stored conversations |
| About GattoCode | Displays application information |
| Exit | Closes the application |

Use the arrow keys to navigate the menu and press Enter to select an option. Number keys can also be used for menu selection.

### 10.3 Asking Questions

Enter the Room Chat menu and type your question.

Example questions:

```text
What is the academic calendar?
```

```text
How much is the tuition fee for Computer Science?
```

```text
What are the admission requirements?
```

```text
How many active students are registered in the university?
```

```text
What student organizations are available?
```

GattoCode will retrieve relevant information from its local database and display the response.

### 10.4 Chat Commands

The following commands are available during a chat session:

| Command | Description |
|---|---|
| `/sumber` | Displays references for the latest retrieved answer |
| `/pro-on` | Activates Pro Mode |
| `/pro-off` | Deactivates Pro Mode and returns to Standard Mode |
| `/keluar` | Exits the current chat session |

Pro Mode can only be activated when the Groq API configuration and required dependencies are available.

### 10.5 Command-Line Interface

GattoCode also supports non-interactive command-line operations.

**Check database availability:**

```bash
bash gattocode.sh --cek-db
```

**Search for information directly:**

```bash
bash gattocode.sh --cari "What is KRS?"
```

These commands allow developers to inspect database availability and test retrieval functionality without entering the interactive menu.

### 10.6 Run Automated Tests

To execute the FAQ and data retrieval test suite:

```bash
bash tests/uji_faq.sh
```

The test suite checks FAQ retrieval, variations of user questions, structured-data queries, and integration between different database sources.

---


# Indo Version
## 1. OVERVIEW
**GattoCode** adalah **asisten informasi akademik berbasis Bash yang dirancang untuk berjalan di lingkungan terminal Linux**.

GattoCode menggabungkan sistem pencarian informasi lokal dengan integrasi AI opsional untuk menyediakan akses percakapan ke informasi akademik dan kampus dari **Meowford University (MU)**.

Aplikasi ini menggunakan Bash sebagai bahasa pemrograman utama dan mesin pencari berbasis AWK untuk memproses pertanyaan pengguna, mengambil informasi yang relevan, dan menghasilkan jawaban. Mode opsional berbasis AI, yang terintegrasi melalui Groq API, menghasilkan jawaban yang lebih fleksibel dengan memanfaatkan informasi database hasil pencarian sebagai konteks.

GattoCode menggunakan arsitektur modular yang memisahkan antarmuka terminal, logika aplikasi, mesin pencari, basis pengetahuan, dan utilitas pembuat data.

**Catatan: Meowford University beserta dataset-nya bersifat fiktif/contoh yang dibuat untuk demonstrasi proyek. Informasi di dalamnya tidak dimaksudkan untuk mewakili catatan resmi universitas yang sebenarnya**.

## 2. FEATURES
- **Interactive Terminal Interface** — Antarmuka terminal berbasis menu dengan navigasi keyboard.
- **Local Information Retrieval** — Mencari informasi akademik menggunakan database yang tersimpan secara lokal tanpa memerlukan layanan AI eksternal.
- **Structured Data Search** — Mengambil informasi dari dataset akademik berbasis CSV, termasuk program studi, statistik mahasiswa, biaya kuliah, dosen, kurikulum, jadwal, dan informasi universitas lainnya.
- **FAQ Search Engine** — Mencari sumber pengetahuan berbasis teks menggunakan pencocokan kata kunci, penanganan sinonim, normalisasi pertanyaan, dan toleransi salah ketik.
- **Standard Mode** — Menghasilkan jawaban langsung dari hasil pencarian database lokal.
- **Pro Mode (AI Integration)** — Menggunakan Groq API untuk menghasilkan jawaban percakapan berdasarkan konteks database hasil pencarian.
- **Source References** — Menyediakan referensi database untuk jawaban yang ditemukan.
- **Conversation History** — Menyimpan percakapan sebelumnya secara lokal.
- **Multi-Intent Query Processing** — Mendukung pertanyaan yang berisi beberapa permintaan informasi independen.
- **Database Integrity Check** — Memeriksa file database yang diperlukan dan melakukan pengecekan konsistensi melalui antarmuka baris perintah.
- **Sample Data Generator** — Membuat, memperkaya, dan memvalidasi dataset akademik contoh.
- **Terminal Graphics** — Menampilkan logo dan aset visual menggunakan Chafa jika tersedia.

## 3. TECHNOLOGY STACK

| Teknologi | Kegunaan |
|---|---|
| GNU Bash | Bahasa pemrograman utama dan orkestrasi aplikasi |
| AWK | Mesin pencari FAQ lokal dan data terstruktur |
| Groq API | Pembuatan jawaban berbasis AI (opsional) |
| cURL | Komunikasi HTTP dengan Groq API |
| jq | Pemrosesan JSON dan pengelolaan payload API |
| Chafa | Menampilkan gambar di dalam terminal |
| CSV | Dataset akademik terstruktur |
| TXT | FAQ dan sumber pengetahuan berbasis teks |
| JSON | Data terstruktur dan respons API |
| TSV | Riwayat percakapan lokal |
| GNU/Linux Utilities | Pemrosesan teks, kontrol terminal, dan operasi sistem |

### Core Technologies

- **Bash** menangani alur aplikasi, interaksi pengguna, konfigurasi, dan integrasi antar komponen.
- **AWK** menjalankan mesin pencari lokal, memisahkan pencocokan FAQ dari pemrosesan data akademik terstruktur.
- **Groq API** menyediakan pembuatan jawaban berbantuan AI secara opsional. API ini tidak diperlukan untuk Standard Mode.
- **Chafa** meningkatkan tampilan terminal dengan merender aset gambar sebagai grafik terminal.

---

## 4. ARCHITECTURE

GattoCode menggunakan arsitektur modular yang memisahkan antarmuka pengguna, logika aplikasi, pengambilan data, dan pengelolaan database.

Setiap komponen memiliki tanggung jawab tertentu dan berkomunikasi dengan komponen lain melalui skrip Bash, variabel lingkungan, dan eksekusi baris perintah.

### 4.1 Architecture Overview

Arsitektur utama aplikasi terdiri dari lapisan-lapisan berikut:

| Lapisan | Komponen | Tanggung Jawab |
|---|---|---|
| Presentation Layer | `gattocode.sh` | Menangani antarmuka terminal dan interaksi pengguna |
| Application Layer | `gattocode_core.sh` | Mengendalikan logika aplikasi dan mengoordinasikan pemrosesan |
| Retrieval Layer | `data_engine.awk` | Mencari dataset akademik terstruktur |
| Retrieval Layer | `faq_engine.awk` | Mencari sumber FAQ berbasis teks |
| Knowledge Base | `Meowford_University/DATABASE/` | Menyimpan informasi akademik dan kampus |
| Data Generation Layer | `meowford_generator/` | Membuat, memperkaya, dan memvalidasi dataset contoh |
| External AI Layer | Groq API | Menyediakan pembuatan jawaban berbantuan AI (opsional) |

### 4.2 Application Architecture

Diagram berikut menggambarkan bagaimana komponen-komponen utama saling berinteraksi:

```text
                 USER
                   |
                   v
          +------------------+
          |   gattocode.sh   |
          |  Terminal UI     |
          +------------------+
                   |
                   | source
                   v
          +----------------------+
          |  gattocode_core.sh   |
          |  Application Logic   |
          +----------------------+
                   |
                   v
          +----------------------+
          |   Query Processing   |
          +----------------------+
                   |
          +--------+--------+
          |                 |
          v                 v
 +----------------+  +----------------+
 | data_engine.awk|  | faq_engine.awk |
 | Structured     |  | FAQ Search     |
 | Data Search    |  | Engine         |
 +----------------+  +----------------+
          |                 |
          v                 v
 +----------------+  +----------------+
 | CSV Datasets   |  | TXT Knowledge  |
 |                |  | Sources        |
 +----------------+  +----------------+
          |                 |
          +--------+--------+
                   |
                   v
          +----------------------+
          |   Response Handling  |
          +----------------------+
                   |
             +-----+-----+
             |           |
             v           v
        Standard       Pro Mode
          Mode            |
             |            v
             |       +------------+
             |       |  Groq API  |
             |       +------------+
             |            |
             +-----+------+
                   |
                   v
          +----------------------+
          |   Terminal Output    |
          +----------------------+
                   |
                   v
          +----------------------+
          | Conversation History |
          +----------------------+
```

### 4.3 Data Generation Architecture

GattoCode juga menyertakan pipeline persiapan data yang terpisah.

```text
+---------------------+
|  generate_data.sh   |
| Generate Sample Data|
+---------------------+
          |
          v
+---------------------+
|  enrich_database.sh |
| Enrich Academic Data|
+---------------------+
          |
          v
+---------------------+
|   verify_data.sh    |
| Validate Data       |
+---------------------+
          |
          v
+---------------------+
| University Database |
| Generated Datasets  |
+---------------------+
          |
          v
+---------------------+
|    GattoCode Core   |
+---------------------+
```

Pipeline pembuatan data berjalan independen dari proses runtime chatbot. Pipeline ini menyiapkan dan memvalidasi dataset yang kemudian digunakan oleh mesin pencari.

---

## 5. DIRECTORY STRUCTURE

Proyek ini diorganisasi ke dalam beberapa direktori, masing-masing bertanggung jawab atas bagian aplikasi yang berbeda.

```text
gattocode/
│
├── README.md
├── gattocode.sh
├── gattocode_prototype.sh
│
├── bot_data/
│   ├── gattocode_core.sh
│   ├── data_engine.awk
│   ├── faq_engine.awk
│   ├── kamus_sinonim.txt
│   └── percakapan.txt
│
├── Meowford_University/
│   ├── AUDIT_KELENGKAPAN_MATA_KULIAH.txt
│   │
│   └── DATABASE/
│       ├── DIREKTORI_FAKULTAS_DAN_PROGRAM_STUDI.csv
│       ├── STATISTIK_MAHASISWA_DAN_PRODI.csv
│       ├── TARIF_SPP_SEMUA_PROGRAM_STUDI.csv
│       ├── DOSEN_PER_PRODI.csv
│       ├── KURIKULUM_MATA_KULIAH_PER_PRODI.csv
│       ├── JADWAL_KULIAH_PER_PRODI_PER_SEMESTER.csv
│       ├── UKM_MEOWFORD.txt
│       ├── FAQ KRS.txt
│       ├── FAQ beasiswa.txt
│       └── ...
│
├── meowford_generator/
│   ├── generate_data.sh
│   ├── enrich_database.sh
│   ├── verify_data.sh
│   ├── rekap_statistik.sh
│   ├── sinkronkan_database.sh
│   ├── test_reproducibility.sh
│   ├── katalog_topik_prodi.txt
│   │
│   └── data/
│       ├── prodi.txt
│       ├── matakuliah.txt
│       ├── mahasiswa.txt
│       ├── nilai.txt
│       └── ips.txt
│
├── assets/
│   └── logo.png
│
├── bg/
│   └── menu.gif
│
├── history/
│   └── chat.tsv
│
├── tests/
│   ├── uji_faq.sh
│   ├── kasus_pertanyaan.txt
│   └── kasus_data.txt
│
└── .gitignore
```

### 5.1 Main Application

| File | Deskripsi |
|---|---|
| `gattocode.sh` | Launcher utama aplikasi. Menangani antarmuka terminal, navigasi menu, interaksi pengguna, dan tampilan jawaban. |
| `gattocode_prototype.sh` | Versi prototipe aplikasi yang menggunakan logika pemrosesan inti yang sama. |

### 5.2 Bot Data

Direktori `bot_data/` berisi komponen inti chatbot.

| File | Deskripsi |
|---|---|
| `gattocode_core.sh` | Logika aplikasi pusat, konfigurasi database, perutean pertanyaan, penanganan jawaban, dan integrasi Groq API. |
| `data_engine.awk` | Memproses dan mencari data akademik terstruktur yang tersimpan dalam file CSV. |
| `faq_engine.awk` | Melakukan pencarian berbasis kata kunci dari sumber FAQ berbasis teks. |
| `kamus_sinonim.txt` | Berisi pemetaan sinonim yang digunakan saat normalisasi pertanyaan. |
| `percakapan.txt` | Menyediakan data referensi percakapan dan FAQ tambahan. |

### 5.3 Meowford University Database

Direktori `Meowford_University/DATABASE/` berisi basis pengetahuan yang digunakan oleh GattoCode.

Direktori ini mencakup dataset terstruktur dan informasi berbasis teks mengenai:

- Profil universitas dan fakultas.
- Program studi dan statistik akademik.
- Data mahasiswa dan status akademik.
- Biaya kuliah dan biaya akademik lainnya.
- Informasi dosen dan tanggung jawab akademik.
- Kurikulum mata kuliah dan jadwal kuliah.
- Jalur penerimaan dan kuota pendaftaran.
- Kalender akademik.
- Beasiswa dan layanan akademik.
- Organisasi mahasiswa dan kegiatan ekstrakurikuler.
- Administrasi akademik dan kontak universitas.

Database menggunakan format CSV dan TXT untuk mengorganisasi informasi sesuai kegunaannya.

`AUDIT_KELENGKAPAN_MATA_KULIAH.txt` adalah laporan audit pendukung yang terletak di luar direktori database runtime.

### 5.4 Meowford Generator

Direktori `meowford_generator/` berisi utilitas untuk membuat, memperkaya, dan memvalidasi dataset akademik.

| File | Deskripsi |
|---|---|
| `generate_data.sh` | Membuat dataset contoh mahasiswa, mata kuliah, nilai, dan akademik. |
| `enrich_database.sh` | Membuat dataset akademik tambahan dan memperkaya catatan database yang ada. |
| `verify_data.sh` | Memvalidasi struktur dan konsistensi dataset. |
| `rekap_statistik.sh` | Menghasilkan ringkasan statistik dari dataset yang dibuat. |
| `sinkronkan_database.sh` | Mengoordinasikan seluruh pipeline pembuatan, pengayaan, dan verifikasi data. |
| `test_reproducibility.sh` | Menguji reproduktibilitas proses pembuatan data. |
| `katalog_topik_prodi.txt` | Menyediakan topik referensi program studi selama pengayaan data. |

**Catatan:** Direktori `meowford_generator/data/` dikecualikan oleh `.gitignore`. Isinya harus dibuat secara lokal setelah repositori di-clone.

### 5.5 Assets, History, and Tests

| Direktori | Deskripsi |
|---|---|
| `assets/` | Menyimpan logo aplikasi dan aset visual. |
| `bg/` | Berisi gambar latar yang digunakan pada tampilan terminal. |
| `history/` | Menyimpan riwayat percakapan lokal dalam format TSV. |
| `tests/` | Berisi skrip dan kasus uji otomatis untuk FAQ dan data terstruktur. |

---

## 6. HOW IT WORKS

GattoCode memproses pertanyaan pengguna melalui pipeline pencarian informasi lokal.

Alih-alih bergantung sepenuhnya pada model AI eksternal, aplikasi ini mencari informasi yang relevan di basis pengetahuan lokalnya.

### 6.1 Query Processing Flow

Urutan umum pemrosesan pertanyaan adalah sebagai berikut:

1. **User Input**

   Pengguna memasukkan pertanyaan melalui antarmuka terminal interaktif yang disediakan oleh `gattocode.sh`.

2. **Core Processing**

   Input diteruskan ke `gattocode_core.sh`, yang mengoordinasikan logika pemrosesan aplikasi.

3. **Query Routing**

   Mesin inti menentukan sumber pencarian mana yang harus menangani pertanyaan.

4. **Data Retrieval**

   Bergantung pada pertanyaannya, sistem menggunakan `data_engine.awk` atau `faq_engine.awk` untuk mencari file database yang relevan.

5. **Response Processing**

   Informasi yang ditemukan diproses dan diteruskan ke mode jawaban yang dipilih.

6. **Response Display**

   GattoCode menampilkan jawaban yang dihasilkan di terminal.

7. **Conversation Storage**

   Percakapan disimpan secara lokal di `history/chat.tsv`.

### 6.2 Local Information Retrieval

GattoCode menggunakan dua mesin pencari utama.

**A. Structured Data Engine**

`data_engine.awk` menangani pertanyaan yang membutuhkan informasi akademik terstruktur.

Mesin ini membaca file CSV dan mencari record-nya menggunakan header kolom dan kondisi pencocokan.

Contoh informasi yang didukung antara lain:

- Direktori program studi.
- Statistik mahasiswa.
- Biaya kuliah.
- Informasi dosen.
- Kurikulum mata kuliah.
- Jadwal kuliah.
- Kontak akademik.
- Kuota penerimaan.

**B. FAQ Search Engine**

`faq_engine.awk` menangani pertanyaan yang berbasis sumber pengetahuan berupa teks.

Proses pencariannya meliputi:

- Normalisasi pertanyaan.
- Normalisasi huruf besar/kecil.
- Penanganan sinonim dan singkatan.
- Normalisasi bentuk kata.
- Koreksi salah ketik menggunakan edit distance.
- Pembobotan kata kunci dan penilaian relevansi.
- Deteksi pertanyaan majemuk.
- Saran pertanyaan yang relevan ketika jawaban yang tepat tidak dapat ditentukan.

### 6.3 Retrieval Priority and Routing

Mesin inti menentukan jalur pencarian yang sesuai.

Untuk pertanyaan data terstruktur secara umum, Data Engine dicari terlebih dahulu. Jika tidak menghasilkan hasil yang dapat digunakan, FAQ Engine digunakan sebagai cadangan.

Kategori pertanyaan tertentu, termasuk UKM, PKKMB, dan organisasi mahasiswa, diarahkan langsung ke sumber FAQ yang ditentukan.

Perutean ini membantu memastikan pertanyaan dijawab menggunakan sumber pengetahuan yang tepat.

### 6.4 Response Modes

GattoCode menyediakan dua mode jawaban.

| Fitur | Standard Mode | Pro Mode |
|---|---|---|
| Pencarian database lokal | Ya | Ya |
| Integrasi AI eksternal | Tidak | Ya |
| Pembuatan jawaban | Hasil pencarian lokal | Groq AI |
| API key diperlukan | Tidak | Ya |
| Koneksi internet | Tidak diperlukan untuk pencarian lokal | Diperlukan |

**Standard Mode**

Standard Mode mengembalikan jawaban langsung dari mesin pencari lokal.

Mode ini tidak memerlukan layanan AI eksternal maupun API key.

**Pro Mode**

Pro Mode mengintegrasikan Groq API untuk menghasilkan jawaban percakapan yang lebih fleksibel.

Aplikasi terlebih dahulu mengambil informasi database yang relevan, lalu memberikan informasi tersebut sebagai konteks kepada model AI.

Pendekatan ini memungkinkan model AI menyusun jawaban berdasarkan basis pengetahuan lokal proyek.

Pro Mode memerlukan Groq API key yang valid, cURL, jq, dan koneksi internet.

### 6.5 Conversation History

GattoCode menyimpan percakapan secara lokal di:

```text
history/chat.tsv
```

Setiap record berisi:

- Waktu percakapan.
- Pertanyaan pengguna.
- Jawaban GattoCode.

Riwayat dapat diakses melalui menu aplikasi.

---

## 7. REQUIREMENTS

Sebelum menginstal GattoCode, pastikan persyaratan berikut tersedia.

### 7.1 Operating Environment

- Lingkungan GNU/Linux.
- Ubuntu adalah lingkungan yang direkomendasikan.
- Windows Subsystem for Linux (WSL) dengan Ubuntu juga dapat digunakan.

### 7.2 Required Dependencies

| Dependensi | Persyaratan | Kegunaan |
|---|---|---|
| Bash | Versi 4.3 atau lebih baru | Runtime aplikasi utama |
| AWK | Implementasi yang kompatibel dengan POSIX | Pencarian dan pemrosesan data |
| GNU Coreutils | Wajib | Utilitas file dan teks |
| sed | Wajib | Pemrosesan teks |
| tput | Wajib | Kontrol terminal |
| Chafa | Opsional | Rendering gambar di terminal |
| cURL | Pro Mode | Permintaan HTTP ke Groq API |
| jq | Pro Mode | Pemrosesan JSON |
| Git | Instalasi dari repositori | Cloning repositori |

Chafa bersifat opsional untuk fungsi chatbot. Tanpa Chafa, GattoCode tetap dapat berjalan, tetapi rendering gambar di terminal tidak akan tersedia.

cURL dan jq hanya diperlukan saat menggunakan Pro Mode.

---

## 8. INSTALLATION

Ikuti langkah-langkah berikut untuk menginstal dan menjalankan GattoCode di Ubuntu Linux.

### 8.1 Install System Dependencies

Perbarui daftar paket:

```bash
sudo apt update
```

Instal paket yang diperlukan:

```bash
sudo apt install -y \
    bash \
    gawk \
    coreutils \
    sed \
    grep \
    util-linux \
    ncurses-bin \
    git
```

Instal Chafa untuk grafik terminal:

```bash
sudo apt install -y chafa
```

Untuk Pro Mode, instal cURL dan jq:

```bash
sudo apt install -y curl jq
```

### 8.2 Clone the Repository

Setelah proyek dipublikasikan ke GitHub, clone repositori:

```bash
git clone https://github.com/icyHollow2627/gattocode.git
```

Ganti `YOUR_USERNAME` dan `YOUR_REPOSITORY` dengan akun GitHub dan nama repositori yang sebenarnya.

Masuk ke direktori proyek:

```bash
cd YOUR_REPOSITORY
```

### 8.3 Generate the Sample Datasets

GattoCode membutuhkan dataset yang dihasilkan di dalam:

```text
meowford_generator/data/
```

Direktori ini dikecualikan dari Git melalui `.gitignore`.

Setelah meng-clone repositori, jalankan skrip sinkronisasi database:

```bash
bash meowford_generator/sinkronkan_database.sh
```

Secara default, skrip ini:

1. Membuat 50.000 record mahasiswa contoh menggunakan seed `42`.
2. Memperkaya database universitas.
3. Memverifikasi dataset yang dihasilkan.
4. Memeriksa file database aplikasi yang diperlukan.
5. Menjalankan pengujian pencarian FAQ dan data.

Skrip ini juga dapat menerima argumen kustom:

```bash
bash meowford_generator/sinkronkan_database.sh 50000 42
```

Argumen pertama menentukan jumlah mahasiswa contoh, sedangkan argumen kedua menentukan random seed.

### 8.4 Check Database Availability

Jalankan perintah verifikasi database:

```bash
bash gattocode.sh --cek-db
```

Perintah ini memeriksa file database yang diperlukan dan melakukan pengecekan konsistensi.

### 8.5 Make the Main Script Executable

```bash
chmod +x gattocode.sh
```

GattoCode kini siap dijalankan.

---

## 9. CONFIGURATION

### 9.1 Groq API Configuration

Pro Mode memerlukan Groq API key yang valid.

Buat direktori konfigurasi aplikasi:

```bash
mkdir -p ~/.config/gattocode
```

Buat file environment:

```bash
nano ~/.config/gattocode/groq.env
```

Tambahkan konfigurasi berikut:

```bash
export GROQ_API_KEY="YOUR_GROQ_API_KEY"
```

Ganti `YOUR_GROQ_API_KEY` dengan API key Anda yang sebenarnya.

Simpan file dan batasi izin aksesnya:

```bash
chmod 600 ~/.config/gattocode/groq.env
```

Aplikasi memuat konfigurasi ini saat Pro Mode diaktifkan.

**Peringatan Keamanan:** Jangan pernah meng-commit Groq API key atau file konfigurasi `groq.env` ke repositori publik.

### 9.2 Terminal Customization

GattoCode menggunakan Chafa untuk merender logo dan aset visualnya di dalam terminal.

Aplikasi mendukung variabel lingkungan untuk menyesuaikan rendering logo:

| Variabel | Deskripsi | Default |
|---|---|---|
| `FONT_RATIO` | Mengatur rasio aspek karakter gambar | `0.40` |
| `LOGO_SIZE` | Mengatur dimensi tampilan logo | `27x18` |
| `TYPE_DELAY` | Mengatur kecepatan animasi pengetikan di terminal | `0.025` |

Contoh:

```bash
FONT_RATIO=0.40 LOGO_SIZE=27x18 ./gattocode.sh
```

Kustomisasi visual tambahan, seperti gambar latar, pemilihan font, transparansi, dan warna tab, bergantung pada emulator terminal yang digunakan.

Pengguna Windows Terminal dapat secara opsional membuat profil GattoCode tersendiri melalui `settings.json`.

Kustomisasi ini tidak diperlukan untuk menjalankan GattoCode di Linux.

---

## 10. USAGE

### 10.1 Start GattoCode

Dari direktori proyek, jalankan:

```bash
./gattocode.sh
```

Atau:

```bash
bash gattocode.sh
```

Aplikasi akan menampilkan menu utama.

### 10.2 Main Menu Navigation

Menu utama menyediakan opsi berikut:

| Menu | Deskripsi |
|---|---|
| Room Chat | Membuka sesi chatbot interaktif |
| History Chat | Menampilkan percakapan yang tersimpan sebelumnya |
| About GattoCode | Menampilkan informasi aplikasi |
| Exit | Menutup aplikasi |

Gunakan tombol panah untuk bernavigasi di menu dan tekan Enter untuk memilih opsi. Tombol angka juga dapat digunakan untuk memilih menu.

### 10.3 Asking Questions

Masuk ke menu Room Chat dan ketik pertanyaan Anda.

Contoh pertanyaan:

```text
What is the academic calendar?
```

```text
How much is the tuition fee for Computer Science?
```

```text
What are the admission requirements?
```

```text
How many active students are registered in the university?
```

```text
What student organizations are available?
```

GattoCode akan mengambil informasi yang relevan dari database lokalnya dan menampilkan jawabannya.

### 10.4 Chat Commands

Perintah berikut tersedia selama sesi chat:

| Perintah | Deskripsi |
|---|---|
| `/sumber` | Menampilkan referensi untuk jawaban terbaru yang ditemukan |
| `/pro-on` | Mengaktifkan Pro Mode |
| `/pro-off` | Menonaktifkan Pro Mode dan kembali ke Standard Mode |
| `/keluar` | Keluar dari sesi chat saat ini |

Pro Mode hanya dapat diaktifkan jika konfigurasi Groq API dan dependensi yang diperlukan tersedia.

### 10.5 Command-Line Interface

GattoCode juga mendukung operasi baris perintah non-interaktif.

**Memeriksa ketersediaan database:**

```bash
bash gattocode.sh --cek-db
```

**Mencari informasi secara langsung:**

```bash
bash gattocode.sh --cari "What is KRS?"
```

Perintah-perintah ini memungkinkan developer memeriksa ketersediaan database dan menguji fungsi pencarian tanpa masuk ke menu interaktif.

### 10.6 Run Automated Tests

Untuk menjalankan rangkaian pengujian FAQ dan pencarian data:

```bash
bash tests/uji_faq.sh
```

Rangkaian pengujian ini memeriksa pencarian FAQ, variasi pertanyaan pengguna, kueri data terstruktur, dan integrasi antar sumber database.

---
