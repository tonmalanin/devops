FROM golang:1.26.1-alpine3.23 AS go
FROM jenkins/jenkins:lts-jdk21
USER root
RUN apt-get update && apt-get install -y --no-install-recommends ansible sshpass openssh-client curl python3 ca-certificates git libatomic1 && rm -rf /var/lib/apt/lists/*
COPY --from=go /usr/local/go /usr/local/go
ENV PATH="/usr/local/go/bin:${PATH}"
USER jenkins
RUN jenkins-plugin-cli --plugins workflow-aggregator git credentials-binding pipeline-build-step allure-jenkins-plugin
