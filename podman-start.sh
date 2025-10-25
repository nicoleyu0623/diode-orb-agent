#!/bin/bash

# configure client
export DIODE_CLIENT_ID="diode-ingest"
export DIODE_CLIENT_SECRET="Dwf9JNHbsgd+wQhmlYCZ0q31SevwH+EG3zuajZ39Ps="

podman pull netboxlabs/orb-agent:latest

# start Orb Agent
podman run -d \
  --name orb-agent \
  --net=host \
  -v ${PWD}/agent.yaml:/opt/orb/agent.yaml:ro \
  -e DIODE_CLIENT_ID \
  -e DIODE_CLIENT_SECRET \
  --restart unless-stopped \
  netboxlabs/orb-agent:latest run -c /opt/orb/agent.yaml

echo "Orb Agent started"
echo "checklog: podman logs -f orb-agent"