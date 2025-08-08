FROM bitnami/spark:3.3.2

USER root

RUN apt-get update && apt-get install tini

RUN mkdir /usr/app
WORKDIR /usr/app

COPY requirements.txt /usr/app
RUN ["python", "-m", "pip", "install", "-r", "requirements.txt"]

COPY app.py /usr/app
COPY entrypoint.sh /usr/entrypoint.sh

EXPOSE 8080

ENTRYPOINT ["/usr/entrypoint.sh"]
CMD ["/usr/entrypoint.sh"]
