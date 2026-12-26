# The sample's API with OpenTelemetry's own instrumentation beside it, as a real product would send it.
ARG PYTHON_IMAGE
FROM ${PYTHON_IMAGE} AS otel
RUN pip install --quiet --root-user-action=ignore --target /otel opentelemetry-distro opentelemetry-exporter-otlp \
    opentelemetry-instrumentation-fastapi opentelemetry-instrumentation-logging opentelemetry-instrumentation-sqlalchemy
FROM tidepool-api
COPY --from=otel /otel /otel
ENV PYTHONPATH=/otel
CMD ["python", "/otel/bin/opentelemetry-instrument", "/app/start"]
