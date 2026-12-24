PYTHON ?= python3
export PYTHONPATH := $(abspath build-common/python)
export PYTHONDONTWRITEBYTECODE := 1

.PHONY: check

check: check-scripts
	shellcheck ci/*.sh

check-scripts: export MYPYPATH := $(PYTHONPATH)
include build-common/mk/check.mk
