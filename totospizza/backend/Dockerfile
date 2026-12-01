# Imagen del backend para Railway (o cualquier hosting con Docker).
# Etapa 1: compila el .jar con Maven
FROM maven:3.9-eclipse-temurin-21 AS build
WORKDIR /app
COPY pom.xml .
RUN mvn -B -q dependency:go-offline
COPY src ./src
RUN mvn -B -q package -DskipTests

# Etapa 2: solo el JRE y el .jar (imagen liviana, usuario sin privilegios)
FROM eclipse-temurin:21-jre-alpine
WORKDIR /app
RUN addgroup -S toto && adduser -S toto -G toto
COPY --from=build /app/target/*.jar app.jar
USER toto

ENV SPRING_PROFILES_ACTIVE=prod \
    JAVA_OPTS="-XX:MaxRAMPercentage=75 -XX:+UseSerialGC -Xss512k"
EXPOSE 8080
ENTRYPOINT ["sh", "-c", "exec java $JAVA_OPTS -jar app.jar"]
