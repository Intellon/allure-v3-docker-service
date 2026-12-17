ARG NODE_VERSION=24
ARG DEBIAN_RELEASE=trixie
ARG BUILD_DATE
ARG BUILD_VERSION
ARG BUILD_REF
ARG ALLURE_RELEASE=3.34.1
ARG UID=1000
ARG GID=1000
# Only used in dev_stage for pylint
ARG PYTHON_VERSION=3.15

######

FROM python:${PYTHON_VERSION}-alpine AS dev_stage
RUN apk update
RUN apk add build-base
RUN pip install --upgrade pip==26.3.1 setuptools==84.2.1 wheel==0.48.0 pylint==4.2.0 waitress==3.0.2 && \
    pip install -Iv Flask==3.1.3 Flask-JWT-Extended==4.7.4 flask-swagger-ui==5.36.0 requests==2.34.2

ENV ROOT_DIR=/code
RUN mkdir -p $ROOT_DIR
WORKDIR $ROOT_DIR
COPY allure-docker-api $ROOT_DIR/allure-docker-api
RUN pylint --rcfile=allure-docker-api/.pylintrc allure-docker-api

######
FROM node:${NODE_VERSION}-${DEBIAN_RELEASE}-slim
ARG NODE_VERSION
ARG BUILD_DATE
ARG BUILD_VERSION
ARG BUILD_REF
ARG ALLURE_RELEASE
ARG UID
ARG GID

LABEL org.opencontainers.image.title="Allure Docker Service" \
    org.opencontainers.image.description="Allure Report 3 as a service with a REST API to manage results, reports and projects." \
    org.opencontainers.image.version=${BUILD_VERSION} \
    org.opencontainers.image.created=${BUILD_DATE} \
    org.opencontainers.image.revision=${BUILD_REF} \
    org.opencontainers.image.source="https://github.com/Intellon/allure-v3-docker-service" \
    org.opencontainers.image.url="https://github.com/Intellon/allure-v3-docker-service" \
    org.opencontainers.image.documentation="https://github.com/Intellon/allure-v3-docker-service#readme" \
    org.opencontainers.image.licenses="Apache-2.0" \
    org.opencontainers.image.vendor="Intellon" \
    org.opencontainers.image.authors="Intellon <development@intellon.io>" \
    org.label-schema.build-date=${BUILD_DATE} \
    org.label-schema.docker.dockerfile="docker/Dockerfile" \
    org.label-schema.license="Apache-2.0" \
    org.label-schema.name="Allure Docker Service" \
    org.label-schema.version=${BUILD_VERSION} \
    org.label-schema.description="Allure Report 3 as a service with a REST API to manage results, reports and projects." \
    org.label-schema.url="https://allurereport.org/" \
    org.label-schema.vcs-ref=${BUILD_REF} \
    org.label-schema.vcs-type="Git" \
    org.label-schema.vcs-url="https://github.com/Intellon/allure-v3-docker-service" \
    authors="Intellon <development@intellon.io>"

RUN apt-get update && \
    apt-get install -y --no-install-recommends \
      tzdata \
      nano \
      curl \
      procps \
      python3 \
      python3-pip && \
    ln -sf /usr/bin/python3 /usr/bin/python && \
    python3 -m pip install --break-system-packages --ignore-installed pip==26.3.1 && \
    apt-get purge -y python3-pip && \
    apt-get autoremove -y && \
    python3 -m pip install --break-system-packages --ignore-installed \
      setuptools==84.2.1 wheel==0.48.0 waitress==3.0.2 pipdeptree==4.2.23 \
      cffi==2.1.1 cryptography==51.0.1 && \
    python3 -m pip install --break-system-packages --ignore-installed --upgrade \
      Flask==3.1.3 Flask-JWT-Extended==4.7.4 flask-swagger-ui==5.36.0 requests==2.34.2 && \
    rm -rf /var/lib/apt/lists/*

RUN npm install -g allure@${ALLURE_RELEASE} && \
    npm cache clean --force && \
    mkdir -p /app

RUN if getent passwd ${UID} > /dev/null 2>&1; then \
      usermod -l allure $(getent passwd ${UID} | cut -d: -f1); \
    else \
      groupadd -g ${GID} allure && useradd -u ${UID} -g ${GID} -m allure; \
    fi && \
    mkdir -p /home/allure && \
    chown -R ${UID}:${GID} /home/allure

ENV PYTHON_VERSION=3
ENV ROOT=/app
ENV ALLURE_HOME=/usr/lib/node_modules/allure
ENV PATH=$PATH:/usr/lib/node_modules/.bin
ENV ALLURE_RESOURCES=$ROOT/resources
ENV RESULTS_DIRECTORY=$ROOT/allure-results
ENV REPORT_DIRECTORY=$ROOT/allure-report
ENV RESULTS_HISTORY=$RESULTS_DIRECTORY/history
ENV REPORT_HISTORY=$REPORT_DIRECTORY/history
ENV ALLURE_VERSION=$ROOT/version
ENV STATIC_CONTENT=$ROOT/allure-docker-api/static
ENV STATIC_CONTENT_PROJECTS=$STATIC_CONTENT/projects
ENV DEFAULT_PROJECT=default
ENV DEFAULT_PROJECT_ROOT=$STATIC_CONTENT_PROJECTS/$DEFAULT_PROJECT
ENV DEFAULT_PROJECT_RESULTS=$DEFAULT_PROJECT_ROOT/results
ENV DEFAULT_PROJECT_REPORTS=$DEFAULT_PROJECT_ROOT/reports
ENV EXECUTOR_FILENAME=executor.json

RUN echo -n $(allure --version) > ${ALLURE_VERSION} && \
    echo "ALLURE_VERSION: "$(cat ${ALLURE_VERSION}) && \
    ln -s $STATIC_CONTENT_PROJECTS $ROOT/projects && \
    ln -s $DEFAULT_PROJECT_REPORTS $ROOT/default-reports

WORKDIR $ROOT
COPY --chown=${UID}:${GID} allure-docker-api $ROOT/allure-docker-api
COPY --chown=${UID}:${GID} allure-docker-scripts $ROOT/
RUN chmod +x $ROOT/*.sh && \
    mkdir $RESULTS_DIRECTORY && \
    mkdir -p $DEFAULT_PROJECT_REPORTS/latest && \
    ln -sf $RESULTS_DIRECTORY $DEFAULT_PROJECT_RESULTS && \
    ln -sf $DEFAULT_PROJECT_REPORTS/latest $REPORT_DIRECTORY && \
    allure generate -o /tmp/resources && \
    mkdir -p $ALLURE_RESOURCES && \
    cp /tmp/resources/app.js $ALLURE_RESOURCES 2>/dev/null || true && \
    cp /tmp/resources/styles.css $ALLURE_RESOURCES 2>/dev/null || true && \
    rm -rf /tmp/resources

RUN chown -R ${UID}:${GID} $ROOT

VOLUME [ "$RESULTS_DIRECTORY" ]

ENV PORT=5050

EXPOSE $PORT

HEALTHCHECK --interval=10s --timeout=60s --retries=3 \
      CMD curl -f http://localhost:$PORT || exit 1

USER allure

CMD $ROOT/runAllureApp.sh & $ROOT/checkAllureResultsFiles.sh
