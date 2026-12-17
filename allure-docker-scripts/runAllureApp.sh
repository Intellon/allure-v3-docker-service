#!/bin/bash
$ROOT/ensureDefaultProject.sh
python${PYTHON_VERSION} $ROOT/allure-docker-api/app.py
