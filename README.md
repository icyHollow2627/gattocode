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

**Note: Meowford University and its datasets are simulation/sample content created for project demonstration. The information is not intended to represent official records of a real university**.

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

Clone the GattoCode repository:

```bash
git clone https://github.com/icyHollow2627/gattocode.git
```

Navigate to the project directory:

```bash
cd gattocode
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

The variables above control rendering inside GattoCode. The font, terminal colors, background image, tab appearance, and profile icon are controlled separately by the Windows Terminal profile.

### 9.3 Windows Terminal Profile

The animated background used by the GattoCode interface is shown below. The same GIF is configured as the Windows Terminal profile background.

![GattoCode animated background preview](bg/menu.gif)

When running GattoCode through WSL Ubuntu in Windows Terminal, use the GattoCode profile below. This is the profile configuration corresponding to the UI design described in this documentation. Add the object to the `profiles.list` array in Windows Terminal's `settings.json`; do not replace the entire settings file.

```json
{
  "name": "GattoCode",
  "guid": "{9c5c39a8-646f-5ab3-94be-fea540881ea5}",
  "commandline": "wsl.exe -d Ubuntu -- bash -lc \"cd /home/icyhollow/gattocode && FONT_RATIO=0.40 LOGO_SIZE=27x18 ./gattocode.sh\"",
  "icon": "\\\\wsl.localhost\\Ubuntu\\home\\icyhollow\\gattocode\\assets\\logo.png",
  "tabTitle": "gattocode",
  "tabColor": "#F9F1A5",
  "font": {
    "face": "Press Start 2P",
    "size": 11,
    "features": { "calt": 0, "liga": 0 }
  },
  "foreground": "#F5E6CC",
  "background": "#120C0A",
  "backgroundImage": "\\\\wsl.localhost\\Ubuntu\\home\\icyhollow\\gattocode\\bg\\menu.gif",
  "backgroundImageOpacity": 0.31,
  "backgroundImageStretchMode": "uniformToFill",
  "backgroundImageAlignment": "center",
  "padding": "24",
  "opacity": 100,
  "elevate": false
}
```

The profile starts GattoCode automatically in WSL Ubuntu and applies the font, colors, animated background, icon, and tab settings specified by the UI design. Keep these values aligned with the UI design so the Windows Terminal appearance remains consistent. The profile is specific to Windows Terminal; it is not needed to run GattoCode directly in a Linux terminal.

Make sure the `Press Start 2P` font is installed in Windows and that the repository remains at `/home/icyhollow/gattocode` in WSL Ubuntu, as specified by the profile.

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
**GattoCode** adalah **asisten informasi akademik berbasis Bash yg dirancang untuk berjalan di lingkungan terminal Linux**.

GattoCode menggabungkan sistem pencarian informasi lokal dgn integrasi AI opsional untuk menyediakan akses percakapan ke informasi akademik dan kampus dari **Meowford University (MU)**.

Aplikasi ini pakai Bash sebagai bahasa pemrograman utama dan search enggine berbasis AWK untuk memproses pertanyaan user, mengambil informasi yg relevan, dan menghasilkan jawaban. Mode opsional berbasis AI, yg terintegrasi melalui Groq API, menghasilkan jawaban yg lebih fleksibel dgn memanfaatkan informasi database hasil pencarian sebagai konteks.

GattoCode pakai arsitektur modular yg memisahkan UI terminal, logika aplikasi, search enggine, knowledge base, dan utility pembuat data.

**Catatan: Meowford University beserta dataset-nya bersifat simulasi/contoh yg dibuat untuk demonstrasi proyek. Informasi di dalamnya gak dimaksudkan untuk mewakili catatan resmi universitas yg sebenarnya**.

## 2. FEATURES
- **Interactive Terminal Interface** — UI terminal berbasis menu dgn navigasi keyboard.
- **Local Information Retrieval** — Mencari informasi akademik pakai database yg tersimpan secara lokal tanpa memerlukan layanan AI eksternal.
- **Structured Data Search** — Mengambil informasi dari dataset akademik berbasis CSV, termasuk program studi, statistik mahasiswa, biaya kuliah, dosen, kurikulum, jadwal, dan informasi universitas lainnya.
- **FAQ Search Engine** — Mencari sumber pengetahuan berbasis teks pakai pencocokan kata kunci, penanganan sinonim, normalisasi pertanyaan, dan toleransi salah ketik.
- **Standard Mode** — Menghasilkan jawaban langsung dari hasil pencarian database lokal.
- **Pro Mode (AI Integration)** — pakai Groq API untuk menghasilkan jawaban percakapan berdasarkan konteks database hasil pencarian.
- **Source References** — Menyediakan referensi database untuk jawaban yg ditemukan.
- **Conversation History** — Menyimpan percakapan sebelumnya secara lokal.
- **Multi-Intent Query Processing** — Mendukung pertanyaan yg berisi beberapa permintaan informasi independen.
- **Database Integrity Check** — Memeriksa file database yg diperlukan dan melakukan pengecekan konsistensi melalui UI baris perintah.
- **Sample Data Generator** — Membuat, memperkaya, dan memvalidasi dataset akademik contoh.
- **Terminal Graphics** — Menampilkan logo dan aset visual pakai Chafa jika tersedia.

## 3. TECHNOLOGY STACK

| Teknologi | Kegunaan |
|---|---|
| GNU Bash | Bahasa pemrograman utama dan orkestrasi aplikasi |
| AWK | Search enggine FAQ lokal dan data terstruktur |
| Groq API | Pembuatan jawaban berbasis AI (opsional) |
| cURL | Komunikasi HTTP dgn Groq API |
| jq | Pemrosesan JSON dan pengelolaan payload API |
| Chafa | Menampilkan gambar di dalam terminal |
| CSV | Dataset akademik terstruktur |
| TXT | FAQ dan sumber pengetahuan berbasis teks |
| JSON | Data terstruktur dan respons API |
| TSV | Riwayat percakapan lokal |
| GNU/Linux Utilities | Pemrosesan teks, kontrol terminal, dan operasi sistem |

### Core Technologies

- **Bash** menangani alur aplikasi, interaksi user, konfigurasi, dan integrasi antar komponen.
- **AWK** menjalankan search enggine lokal, memisahkan pencocokan FAQ dari pemrosesan data akademik terstruktur.
- **Groq API** menyediakan pembuatan jawaban berbantuan AI secara opsional. API ini gak diperlukan untuk Standard Mode.
- **Chafa** meningkatkan tampilan terminal dgn merender aset gambar sebagai grafik terminal.

---

## 4. ARCHITECTURE

GattoCode pakai arsitektur modular yg memisahkan UI user, logika aplikasi, pengambilan data, dan pengelolaan database.

Setiap komponen memiliki tanggung jawab tertentu dan berkomunikasi dgn komponen lain melalui skrip Bash, variabel lingkungan, dan eksekusi baris perintah.

### 4.1 Architecture Overview

Arsitektur utama aplikasi terdiri dari lapisan-lapisan berikut:

| Lapisan | Komponen | Tanggung Jawab |
|---|---|---|
| Presentation Layer | `gattocode.sh` | Menangani UI terminal dan interaksi user |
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

GattoCode juga menyertakan pipeline persiapan data yg terpisah.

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

Pipeline pembuatan data berjalan independen dari proses runtime chatbot. Pipeline ini menyiapkan dan memvalidasi dataset yg kemudian digunakan oleh search enggine.

---

## 5. DIRECTORY STRUCTURE

Proyek ini diorganisasi ke dalam beberapa directory, masing-masing bertanggung jawab atas bagian aplikasi yg berbeda.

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
| `gattocode.sh` | Launcher utama aplikasi. Menangani UI terminal, navigasi menu, interaksi user, dan tampilan jawaban. |
| `gattocode_prototype.sh` | Versi prototipe aplikasi yg pakai logika pemrosesan inti yg sama. |

### 5.2 Bot Data

Directory `bot_data/` berisi komponen inti chatbot.

| File | Deskripsi |
|---|---|
| `gattocode_core.sh` | Logika aplikasi pusat, konfigurasi database, perutean pertanyaan, penanganan jawaban, dan integrasi Groq API. |
| `data_engine.awk` | Memproses dan mencari data akademik terstruktur yg tersimpan dalam file CSV. |
| `faq_engine.awk` | Melakukan pencarian berbasis kata kunci dari sumber FAQ berbasis teks. |
| `kamus_sinonim.txt` | Berisi pemetaan sinonim yg digunakan saat normalisasi pertanyaan. |
| `percakapan.txt` | Menyediakan data referensi percakapan dan FAQ tambahan. |

### 5.3 Meowford University Database

Directory `Meowford_University/DATABASE/` berisi knowledge base yg digunakan oleh GattoCode.

Directory ini mencakup dataset terstruktur dan informasi berbasis teks mengenai:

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

Database pakai format CSV dan TXT untuk mengorganisasi informasi sesuai kegunaannya.

`AUDIT_KELENGKAPAN_MATA_KULIAH.txt` adalah laporan audit pendukung yg terletak di luar directory database runtime.

### 5.4 Meowford Generator

Directory `meowford_generator/` berisi utilitas untuk membuat, memperkaya, dan memvalidasi dataset akademik.

| File | Deskripsi |
|---|---|
| `generate_data.sh` | Membuat dataset contoh mahasiswa, mata kuliah, nilai, dan akademik. |
| `enrich_database.sh` | Membuat dataset akademik tambahan dan memperkaya catatan database yg ada. |
| `verify_data.sh` | Memvalidasi struktur dan konsistensi dataset. |
| `rekap_statistik.sh` | Menghasilkan ringkasan statistik dari dataset yg dibuat. |
| `sinkronkan_database.sh` | Mengoordinasikan seluruh pipeline pembuatan, pengayaan, dan verifikasi data. |
| `test_reproducibility.sh` | Menguji reproduktibilitas proses pembuatan data. |
| `katalog_topik_prodi.txt` | Menyediakan topik referensi program studi selama pengayaan data. |

**Catatan:** Directory `meowford_generator/data/` dikecualikan oleh `.gitignore`. Isinya harus dibuat secara lokal setelah repository di-clone.

### 5.5 Assets, History, and Tests

| Directory | Deskripsi |
|---|---|
| `assets/` | Menyimpan logo aplikasi dan aset visual. |
| `bg/` | Berisi gambar latar yg digunakan pada tampilan terminal. |
| `history/` | Menyimpan riwayat percakapan lokal dalam format TSV. |
| `tests/` | Berisi skrip dan kasus uji otomatis untuk FAQ dan data terstruktur. |

---

## 6. HOW IT WORKS

GattoCode memproses pertanyaan user melalui pipeline pencarian informasi lokal.

Alih-alih bergantung sepenuhnya pada model AI eksternal, aplikasi ini mencari informasi yg relevan di knowledge base lokalnya.

### 6.1 Query Processing Flow

Urutan umum pemrosesan pertanyaan adalah sebagai berikut:

1. **User Input**

   user memasukkan pertanyaan melalui UI terminal interaktif yg disediakan oleh `gattocode.sh`.

2. **Core Processing**

   Input diteruskan ke `gattocode_core.sh`, yg mengoordinasikan logika pemrosesan aplikasi.

3. **Query Routing**

   Mesin inti menentukan sumber pencarian mana yg harus menangani pertanyaan.

4. **Data Retrieval**

   Bergantung pada pertanyaannya, sistem pakai `data_engine.awk` atau `faq_engine.awk` untuk mencari file database yg relevan.

5. **Response Processing**

   Informasi yg ditemukan diproses dan diteruskan ke mode jawaban yg dipilih.

6. **Response Display**

   GattoCode menampilkan jawaban yg dihasilkan di terminal.

7. **Conversation Storage**

   Percakapan disimpan secara lokal di `history/chat.tsv`.

### 6.2 Local Information Retrieval

GattoCode pakai dua search enggine utama.

**A. Structured Data Engine**

`data_engine.awk` menangani pertanyaan yg membutuhkan informasi akademik terstruktur.

Mesin ini membaca file CSV dan mencari record-nya pakai header kolom dan kondisi pencocokan.

Contoh informasi yg didukung antara lain:

- Directory program studi.
- Statistik mahasiswa.
- Biaya kuliah.
- Informasi dosen.
- Kurikulum mata kuliah.
- Jadwal kuliah.
- Kontak akademik.
- Kuota penerimaan.

**B. FAQ Search Engine**

`faq_engine.awk` menangani pertanyaan yg berbasis sumber pengetahuan berupa teks.

Proses pencariannya meliputi:

- Normalisasi pertanyaan.
- Normalisasi huruf besar/kecil.
- Penanganan sinonim dan singkatan.
- Normalisasi bentuk kata.
- Koreksi salah ketik pakai edit distance.
- Pembobotan kata kunci dan penilaian relevansi.
- Deteksi pertanyaan majemuk.
- Saran pertanyaan yg relevan ketika jawaban yg tepat gak bisa ditentukan.

### 6.3 Retrieval Priority and Routing

Mesin inti menentukan jalur pencarian yg sesuai.

Untuk pertanyaan data terstruktur secara umum, Data Engine dicari terlebih dahulu. Jika gak menghasilkan hasil yg bisa digunakan, FAQ Engine digunakan sebagai cadangan.

Kategori pertanyaan tertentu, termasuk UKM, PKKMB, dan organisasi mahasiswa, diarahkan langsung ke sumber FAQ yg ditentukan.

Perutean ini membantu memastikan pertanyaan dijawab pakai sumber pengetahuan yg tepat.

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

Standard Mode mengembalikan jawaban langsung dari search enggine lokal.

Mode ini gak memerlukan layanan AI eksternal maupun API key.

**Pro Mode**

Pro Mode mengintegrasikan Groq API untuk menghasilkan jawaban percakapan yg lebih fleksibel.

Aplikasi terlebih dahulu mengambil informasi database yg relevan, lalu memberikan informasi tersebut sebagai konteks kepada model AI.

Pendekatan ini memungkinkan model AI menyusun jawaban berdasarkan knowledge base lokal proyek.

Pro Mode memerlukan Groq API key yg valid, cURL, jq, dan koneksi internet.

### 6.5 Conversation History

GattoCode menyimpan percakapan secara lokal di:

```text
history/chat.tsv
```

Setiap record berisi:

- Waktu percakapan.
- Pertanyaan user.
- Jawaban GattoCode.

Riwayat bisa diakses melalui menu aplikasi.

---

## 7. REQUIREMENTS

Sebelum menginstal GattoCode, pastikan persyaratan berikut tersedia.

### 7.1 Operating Environment

- Lingkungan GNU/Linux.
- Ubuntu adalah lingkungan yg direkomendasikan.
- Windows Subsystem for Linux (WSL) dgn Ubuntu juga bisa digunakan.

### 7.2 Required Dependencies

| Dependensi | Persyaratan | Kegunaan |
|---|---|---|
| Bash | Versi 4.3 atau lebih baru | Runtime aplikasi utama |
| AWK | Implementasi yg kompatibel dgn POSIX | Pencarian dan pemrosesan data |
| GNU Coreutils | Wajib | Utilitas file dan teks |
| sed | Wajib | Pemrosesan teks |
| tput | Wajib | Kontrol terminal |
| Chafa | Opsional | Rendering gambar di terminal |
| cURL | Pro Mode | Permintaan HTTP ke Groq API |
| jq | Pro Mode | Pemrosesan JSON |
| Git | Instalasi dari repository | Cloning repository |

Chafa bersifat opsional untuk fungsi chatbot. Tanpa Chafa, GattoCode tetap bisa berjalan, tetapi rendering gambar di terminal gak akan tersedia.

cURL dan jq hanya diperlukan saat pakai Pro Mode.

---

## 8. INSTALLATION

Ikuti langkah-langkah berikut untuk menginstal dan menjalankan GattoCode di Ubuntu Linux.

### 8.1 Install System Dependencies

Perbarui daftar paket:

```bash
sudo apt update
```

Instal paket yg diperlukan:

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

Clone repository GattoCode:

```bash
git clone https://github.com/icyHollow2627/gattocode.git
```

Masuk ke directory proyek:

```bash
cd gattocode
```

### 8.3 Generate the Sample Datasets

GattoCode membutuhkan dataset yg dihasilkan di dalam:

```text
meowford_generator/data/
```

Directory ini dikecualikan dari Git melalui `.gitignore`.

Setelah meng-clone repository, jalankan skrip sinkronisasi database:

```bash
bash meowford_generator/sinkronkan_database.sh
```

Secara default, skrip ini:

1. Membuat 50.000 record mahasiswa contoh pakai seed `42`.
2. Memperkaya database universitas.
3. Memverifikasi dataset yg dihasilkan.
4. Memeriksa file database aplikasi yg diperlukan.
5. Jalankan pengujian pencarian FAQ dan data.

Skrip ini juga bisa menerima argumen kustom:

```bash
bash meowford_generator/sinkronkan_database.sh 50000 42
```

Argumen pertama menentukan jumlah mahasiswa contoh, sedangkan argumen kedua menentukan random seed.

### 8.4 Check Database Availability

Jalankan perintah verifikasi database:

```bash
bash gattocode.sh --cek-db
```

Perintah ini memeriksa file database yg diperlukan dan melakukan pengecekan konsistensi.

### 8.5 Make the Main Script Executable

```bash
chmod +x gattocode.sh
```

GattoCode kini siap dijalankan.

---

## 9. CONFIGURATION

### 9.1 Groq API Configuration

Pro Mode memerlukan Groq API key yg valid.

Buat directory konfigurasi aplikasi:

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

Ganti `YOUR_GROQ_API_KEY` dgn API key Anda yg sebenarnya.

Simpan file dan batasi izin aksesnya:

```bash
chmod 600 ~/.config/gattocode/groq.env
```

Aplikasi memuat konfigurasi ini saat Pro Mode diaktifkan.

**Peringatan Keamanan:** Jangan pernah mengcommit Groq API key atau file konfigurasi `groq.env` ke repository publik.

### 9.2 Terminal Customization

GattoCode pakai Chafa untuk merender logo dan aset visualnya di dalam terminal.

Aplikasi mendukung variabel lingkungan untuk menyesuaikan rendering logo:

| Variabel | Deskripsi | Default |
|---|---|---|
| `FONT_RATIO` | Mengatur rasio aspek karakter gambar | `0.40` |
| `LOGO_SIZE` | Mengatur dimensi tampilan logo | `27x18` |
| `TYPE_DELAY` | Mengatur kecepatan animasi typing di terminal | `0.025` |

Contoh:

```bash
FONT_RATIO=0.40 LOGO_SIZE=27x18 ./gattocode.sh
```

Variabel di atas mengatur rendering di dalam GattoCode. Sementara itu, font, warna terminal, gambar latar, tampilan tab, dan ikon profil diatur secara terpisah melalui profil Windows Terminal.

### 9.3 Windows Terminal Profile

Latar animasi yang digunakan pada tampilan GattoCode ditampilkan di bawah ini. GIF yang sama juga dipasang sebagai background pada profil Windows Terminal.

![Pratinjau background animasi GattoCode](bg/menu.gif)

Saat menjalankan GattoCode melalui WSL Ubuntu di Windows Terminal, gunakan profil GattoCode berikut. Konfigurasi ini merupakan profil yang sesuai dengan rancangan UI Design yang dijelaskan dalam dokumentasi ini. Tambahkan objek tersebut ke dalam array `profiles.list` pada `settings.json` Windows Terminal; jangan mengganti seluruh isi file pengaturan.

```json
{
  "name": "GattoCode",
  "guid": "{9c5c39a8-646f-5ab3-94be-fea540881ea5}",
  "commandline": "wsl.exe -d Ubuntu -- bash -lc \"cd /home/icyhollow/gattocode && FONT_RATIO=0.40 LOGO_SIZE=27x18 ./gattocode.sh\"",
  "icon": "\\\\wsl.localhost\\Ubuntu\\home\\icyhollow\\gattocode\\assets\\logo.png",
  "tabTitle": "gattocode",
  "tabColor": "#F9F1A5",
  "font": {
    "face": "Press Start 2P",
    "size": 11,
    "features": { "calt": 0, "liga": 0 }
  },
  "foreground": "#F5E6CC",
  "background": "#120C0A",
  "backgroundImage": "\\\\wsl.localhost\\Ubuntu\\home\\icyhollow\\gattocode\\bg\\menu.gif",
  "backgroundImageOpacity": 0.31,
  "backgroundImageStretchMode": "uniformToFill",
  "backgroundImageAlignment": "center",
  "padding": "24",
  "opacity": 100,
  "elevate": false
}
```

Profil ini menjalankan GattoCode secara otomatis di WSL Ubuntu dan menerapkan font, warna, latar animasi, ikon, serta pengaturan tab sesuai rancangan UI Design. Pertahankan nilai konfigurasi tersebut agar tampilan Windows Terminal tetap konsisten dengan rancangan antarmuka. Profil ini khusus untuk Windows Terminal dan tidak diperlukan untuk menjalankan GattoCode langsung di terminal Linux.

Pastikan font `Press Start 2P` sudah terpasang di Windows dan repository berada di `/home/icyhollow/gattocode` pada WSL Ubuntu, sesuai path yang digunakan dalam profil.

---

## 10. USAGE

### 10.1 Start GattoCode

Dari directory proyek, jalankan:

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
| History Chat | Menampilkan percakapan yg tersimpan sebelumnya |
| About GattoCode | Menampilkan informasi aplikasi |
| Exit | Menutup aplikasi |

Gunakan tombol panah untuk bernavigasi di menu dan tekan Enter untuk memilih opsi. Tombol angka juga bisa digunakan untuk memilih menu.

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

GattoCode akan mengambil informasi yg relevan dari database lokalnya dan menampilkan jawabannya.

### 10.4 Chat Commands

Perintah berikut tersedia selama sesi chat:

| Perintah | Deskripsi |
|---|---|
| `/sumber` | Menampilkan referensi untuk jawaban terbaru yg ditemukan |
| `/pro-on` | Mengaktifkan Pro Mode |
| `/pro-off` | Menonaktifkan Pro Mode dan kembali ke Standard Mode |
| `/keluar` | Keluar dari sesi chat saat ini |

Pro Mode hanya bisa diaktifkan jika konfigurasi Groq API dan dependensi yg diperlukan tersedia.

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

Rangkaian pengujian ini memeriksa pencarian FAQ, variasi pertanyaan user, query data terstruktur, dan integrasi antar sumber database.

---
