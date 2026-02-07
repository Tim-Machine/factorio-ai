FROM python:3.13.11-slim

WORKDIR /app

COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Mem0's xAI client expects config.xai_base_url but BaseLlmConfig doesn't define it.
# Patch to use getattr so XAI_API_BASE env var is used when attribute is missing.
RUN sed -i 's/self\.config\.xai_base_url/getattr(self.config, "xai_base_url", None)/g' \
    /usr/local/lib/python3.12/site-packages/mem0/llms/xai.py

COPY main.py .

EXPOSE 8000

ENV PYTHONUNBUFFERED=1

CMD ["uvicorn", "main:app", "--host", "0.0.0.0", "--port", "8000"]
