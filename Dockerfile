FROM python:3.11-slim

RUN apt-get update && apt-get install -y git dos2unix && rm -rf /var/lib/apt/lists/*
RUN useradd -d /home/container -m container

USER container
ENV USER=container HOME=/home/container
WORKDIR /home/container

COPY ./entrypoint.sh /entrypoint.sh
USER root
RUN dos2unix /entrypoint.sh && chmod +x /entrypoint.sh
USER container

CMD ["/bin/bash", "/entrypoint.sh"]
