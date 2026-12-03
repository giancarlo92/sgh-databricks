FROM python:3.11-slim-bookworm

RUN apt-get update \
    && apt-get install -y --no-install-recommends postgresql-client \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --gid 10001 sgh-worker \
    && useradd --uid 10001 --gid 10001 --create-home sgh-worker

WORKDIR /app
COPY worker.py transport.py batches.py admission.py scheduling.py economy.py projected.py /app/
COPY contracts/ /app/contracts/
COPY postgres/ /app/postgres/
COPY docker/read-source.sh /app/read-source.sh
RUN chmod 0555 /app/read-source.sh

ENV PYTHONDONTWRITEBYTECODE=1 SGH_BRONZE_CATALOG=bronze SGH_SOURCE_READER=/app/read-source.sh
USER 10001:10001
ENTRYPOINT ["python", "-u"]
CMD ["/app/worker.py"]
