# SmartReport Studio

SmartReport Studio 是面向课程报告、实验报告和调研报告的智能生成工作台。它支持项目和模板管理、参考资料上传解析、Agent 分阶段生成、质量审核、版本恢复及文档导出。

## 技术栈

- 前端：React 18、TypeScript、Vite、Ant Design、Zustand
- 后端：Python 3.11+、FastAPI、SQLAlchemy Async、Pydantic
- 数据：本机 SQLite；可选 PostgreSQL/pgvector
- 模型：OpenAI 兼容 API，默认配置 DeepSeek
- 文档：python-docx、pdfplumber、openpyxl、pandas、WeasyPrint

## 快速启动

准备 Python 3.11+ 和 Node.js 20+。默认使用项目本地 SQLite 数据库，不需要 Docker。

1. 运行 `setup.bat`。它会创建项目专属 `.venv` 并在其中安装 Python 依赖，同时安装前端依赖。
2. 若 `backend/.env` 不存在，从 `backend/.env.example` 复制并填写 `LLM_API_KEY`；已有 `.env` 时保留原文件。
3. 在项目根目录运行 `start.bat`。脚本隐藏启动后端和前端进程，把日志写入 `.runtime/`。
4. 脚本会自动打开前端；API 文档地址会在启动窗口中显示。
运行 `stop.bat` 可隐藏停止后端和前端。SQLite 数据保存在 `backend/smartreport.db`；启动日志保存在 `.runtime/`。

手动安装后端依赖（PowerShell）：

```powershell
cd D:\assignment\bishe
python -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r backend\requirements-simple.txt
```

手动启动（PowerShell，默认本地 SQLite）：

```powershell
# backend 目录
cd backend
$env:DATABASE_URL = "sqlite+aiosqlite:///D:/assignment/bishe/backend/smartreport.db"
..\.venv\Scripts\python.exe -m uvicorn app.main:app --reload --port 8000

# frontend 目录
cd ..\frontend
npm install
npm run dev
```

## Docker 启动

安装并启动 Docker Desktop 后，在项目根目录运行：

```powershell
docker compose up --build -d
docker compose ps
```

前端地址为 <http://localhost:5180>，后端文档为 <http://localhost:8010/docs>。Compose 会启动 PostgreSQL（含 pgvector）、Redis、FastAPI 和 Nginx 前端；数据库和上传文件放在 Docker 持久卷中。首次构建需要下载基础镜像和安装依赖。

报告生成需要模型服务密钥。可将 `.env.example` 复制为项目根目录的 `.env`，填写 `LLM_API_KEY` 后重启后端：

```powershell
if (-not (Test-Path .env)) { Copy-Item .env.example .env }
docker compose up --build -d
```

不配置密钥时，应用和项目、模板、文件管理仍可运行，但无法调用模型生成报告。查看容器日志使用 `docker compose logs -f backend frontend`；停止服务使用 `docker compose down`。数据库和上传文件会保留。

本地开发仍可按上面的 `setup.bat` 和 `start.bat` 使用 SQLite，不依赖 Docker。

## 主要流程

创建项目 → 上传资料/配置模板 → 创建报告任务 → 规划与检索 → 可选 Excel 分析 → 逐章写作与审核修订 → 预览、恢复版本或导出。

当前上传的解析文本会直接作为报告资料；项目文件列表里的数据库图标可将解析文本加入知识库，检索使用关键词匹配（向量嵌入不可用时也能入库）。联网搜索未接入。报告生成需配置模型 API Key；PDF 导出需系统具备 WeasyPrint 运行库。

## 验证

```powershell
cd frontend
npm run build

cd ..\backend
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
```

毕业设计说明、答辩演示流程和系统边界见 [毕业设计说明.md](毕业设计说明.md) 与 [答辩材料.md](答辩材料.md)。
