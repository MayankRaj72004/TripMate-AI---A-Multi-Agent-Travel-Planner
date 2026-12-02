# TripMate AI — Multi-Agent Travel Planner

TripMate AI is a full-stack, multi-agent AI travel planning application built with **LangGraph**, **FastAPI**, **Groq**, **Tavily**, **AviationStack**, and **PostgreSQL**, packaged with **Docker** and automated on **AWS** using **Terraform**, **Ansible**, and **Nagios Core**.

---

## Features

- **Multi-Agent Travel Pipeline (LangGraph):**
  - **Flight Agent:** Looks up flight information using AviationStack, `airportsdata`, and `pycountry`.
  - **Hotel Agent:** Searches hotel recommendations via Tavily Search.
  - **Itinerary Agent:** Synthesizes flight and hotel results into a practical, budget-aware itinerary using Groq (`ChatGroq`).
  - **Final Response Agent:** Formats the final plan into structured sections (Trip Summary, Flight Information, Hotel Suggestions, Day-by-Day Itinerary, Estimated Budget, and Final Recommendations).
- **Persistent Conversation State:** Uses `langgraph-checkpoint-postgres` (`PostgresSaver`) backed by PostgreSQL to maintain thread state per `thread_id`.
- **Interactive Web UI:**
  - Prompt input with quick-start trip presets and `Ctrl + Enter` shortcut.
  - Live backend status indicator (`Online` / `Offline` via `/health`).
  - Formatted Markdown rendering (`marked.js`), one-click copy, and client-side PDF export (`html2pdf.js`).
- **Production-Ready DevOps Automation:**
  - Single-container **Docker** + **Docker Compose** build serving both the FastAPI API and frontend assets.
  - **Terraform** IaC for AWS VPC, public subnet, internet gateway, security groups, Elastic IP, and Ubuntu 24.04 EC2 instances.
  - **Ansible** + **Ansible Vault** playbooks for automated Docker deployment and **Nagios Core 4** monitoring.

---

## Architecture

```text
User Browser
    │
    ▼  HTTP :8000
FastAPI (Backend/app.py) ──► Serves Frontend (Frontend/templates + Frontend/static)
    │
    ▼  POST /api/travel
LangGraph StateGraph (Backend/backend.py)
    ├── 1. flight_agent    ──► AviationStack API (Backend/tools/flight_tool.py)
    ├── 2. hotel_agent     ──► Tavily Search API (Backend/tools/tavily_tool.py)
    ├── 3. itinerary_agent ──► Groq LLM
    └── 4. final_agent     ──► Groq LLM
            │
            └── Checkpointer (PostgresSaver, TLS) ──► PostgreSQL (e.g., Render)

Monitoring (AWS Deployment):
Nagios EC2 (:80, Digest Auth) ──► Checks /health & TCP :8000 on App EC2
```

---

## Tech Stack

| Layer | Technologies |
|---|---|
| **Backend & Agents** | Python 3.11, FastAPI, Uvicorn, LangGraph, LangChain, Groq (`langchain-groq`), Pydantic |
| **External Integrations** | AviationStack API, Tavily Search (`tavily-python`), `airportsdata`, `pycountry` |
| **Database / Memory** | PostgreSQL (`psycopg[binary]`, `langgraph-checkpoint-postgres`) |
| **Frontend** | HTML5, CSS3, Vanilla JavaScript, Jinja2, `marked.js`, `html2pdf.js` |
| **Containers & Cloud** | Docker, Docker Compose, AWS (VPC, EC2, EIP, Security Groups), Terraform, Ansible, Nagios Core 4 |

---

## Project Structure

```text
TripMate-AI---A-Multi-Agent-Travel-Planner/
├── Backend/
│   ├── app.py                     # FastAPI server, CORS, static/template mounting, API routes
│   ├── backend.py                 # LangGraph StateGraph agents & PostgreSQL checkpointer
│   ├── requirements.txt           # Python dependencies
│   ├── .env.example               # Environment variable template (no real secrets)
│   └── tools/
│       ├── flight_tool.py         # AviationStack flight lookup & airport/country resolution
│       └── tavily_tool.py         # Tavily web search wrapper for hotel discovery
├── Frontend/
│   ├── static/
│   │   ├── script.js              # API calls, /health check, Markdown & PDF export
│   │   └── style.css              # Responsive dark-glass UI & print styles
│   └── templates/
│       └── index.html             # Main web interface
├── DevOps/
│   ├── README.md                  # Full AWS + Terraform + Ansible + Nagios deployment guide
│   ├── terraform/aws/             # AWS VPC, security groups, EC2 instances & Elastic IP
│   └── ansible/                   # Inventory template, Vault template, playbooks & Nagios config
├── Dockerfile                     # Single-image build for FastAPI + Frontend
├── compose.yaml                   # Docker Compose service definition
├── .dockerignore
├── .gitignore
└── LICENSE
```

---

## Getting Started (Local Development)

### 1. Prerequisites

- Python **3.11+**
- A **PostgreSQL** database URL (external URL with SSL, e.g., Render PostgreSQL)
- API keys for:
  - [Groq](https://console.groq.com/) (`GROQ_API_KEY`)
  - [Tavily](https://tavily.com/) (`TAVILY_API_KEY`)
  - [AviationStack](https://aviationstack.com/) (`AVIATIONSTACK_API_KEY`)

### 2. Clone the Repository

```bash
git clone https://github.com/MayankRaj72004/TripMate-AI---A-Multi-Agent-Travel-Planner.git
cd TripMate-AI---A-Multi-Agent-Travel-Planner
```

### 3. Configure Environment Variables

Copy `Backend/.env.example` to `Backend/.env` and fill in your credentials:

```bash
cp Backend/.env.example Backend/.env
```

```env
GROQ_API_KEY=your_groq_api_key
DATABASE_URL=postgresql://user:password@host/dbname?sslmode=require
TAVILY_API_KEY=your_tavily_api_key
AVIATIONSTACK_API_KEY=your_aviationstack_api_key
DEFAULT_ORIGIN_IATA=DEL
```

### 4. Run Locally with Python

**Windows (PowerShell):**

```powershell
python -m venv Backend\venv
Backend\venv\Scripts\pip.exe install -r Backend\requirements.txt
Backend\venv\Scripts\python.exe Backend\app.py
```

**Linux / macOS:**

```bash
python3 -m venv Backend/venv
source Backend/venv/bin/activate
pip install -r Backend/requirements.txt
python Backend/app.py
```

Open **http://127.0.0.1:8000/** in your browser.

### 5. Run Locally with Docker Compose

With `Backend/.env` configured:

```bash
docker compose up -d --build
```

Verify health:

```bash
curl http://127.0.0.1:8000/health
```

---

## API Endpoints

| Method | Endpoint | Description |
|---|---|---|
| `GET` | `/` | Serves the TripMate AI web interface (`Frontend/templates/index.html`). |
| `POST` | `/api/travel` | Runs the multi-agent travel planner for a user query. |
| `GET` | `/health` | Returns service health (`{"status": "ok", "message": "AI Travel Planner API is running"}`). |

### Example `POST /api/travel` Request

```json
{
  "message": "Plan a 5 days Dubai trip from Delhi with flights, hotels and sightseeing.",
  "thread_id": null
}
```

---

## AWS Deployment (Terraform + Ansible + Nagios)

This repository includes full Infrastructure-as-Code and configuration management under `DevOps/`:

1. **Provision AWS Infrastructure:** Use [DevOps/terraform/aws](DevOps/terraform/aws/README.md) to create the VPC, public subnet, security groups, Elastic IP, `tripmate-app` (`t3.small`), and `tripmate-nagios` (`t3.micro`).
2. **Allowlist Database IP:** Add Terraform's `render_postgres_allowlist_cidr` output to your Render PostgreSQL external IP allow list.
3. **Configure Secrets & Deploy:** Use [DevOps/ansible](DevOps/ansible/README.md) with Ansible Vault and run:
   ```bash
   ansible-playbook playbooks/site.yml --ask-vault-pass
   ```
   This deploys the Dockerized app via `playbooks/deploy_app.yml` and configures Nagios Core 4 + Apache Digest authentication via `playbooks/install_nagios.yml`.

See [DevOps/README.md](DevOps/README.md) for the complete step-by-step walkthrough.

---

## License

This project is licensed under the **MIT License** — see the [LICENSE](LICENSE) file for details.
