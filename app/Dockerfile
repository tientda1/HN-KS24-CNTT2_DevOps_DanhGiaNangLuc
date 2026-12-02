# Giai đoạn build: có Gradle + JDK 17
FROM gradle:8.10.2-jdk17-alpine AS build
WORKDIR /src

COPY settings.gradle build.gradle ./
COPY src ./src
RUN gradle --no-daemon bootJar

# Giai đoạn chạy: chỉ có JRE 17 và tệp jar
FROM eclipse-temurin:17-jre-alpine
WORKDIR /app

RUN addgroup -S shoplite && adduser -S shoplite -G shoplite
COPY --from=build --chown=shoplite:shoplite /src/build/libs/shoplite.jar ./app.jar

ARG APP_VERSION=dev
ENV APP_VERSION=${APP_VERSION}

USER shoplite
EXPOSE 8080

HEALTHCHECK --interval=10s --timeout=3s --start-period=30s --retries=5 \
  CMD wget -qO- http://127.0.0.1:8080/actuator/health || exit 1

ENTRYPOINT ["java", "-jar", "/app/app.jar"]
