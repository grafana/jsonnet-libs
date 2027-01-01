.PHONY: tests

vendor jsonnetfile.lock.json: jsonnetfile.json
	jb install

tests: jsonnetfile.lock.json vendor
	jsonnet -J vendor/ ./test_autoscaling.libsonnet
	jsonnet -J vendor/ ./test_legacy.libsonnet
	jsonnet -J vendor/ ./test_dashboard.libsonnet
	@if output=$$(jsonnet -J vendor/ ./conflicting_panels.jsonnet 2>&1); then \
		echo "Expected conflicting panel definitions to fail"; exit 1; \
	else \
		echo "$$output" | grep -Fq "Conflicting definitions for panel 'same'" || { echo "$$output"; exit 1; }; \
	fi
	jsonnet -J vendor/ ./dashboard.jsonnet > /dev/null
