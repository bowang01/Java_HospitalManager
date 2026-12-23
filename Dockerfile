FROM maven:3.9.9-eclipse-temurin-8 AS build
WORKDIR /app
COPY pom.xml .
COPY src ./src
RUN mvn -B -DskipTests package

FROM eclipse-temurin:8-jre
WORKDIR /app
COPY --from=build /app/target/*.jar app.jar
COPY hospital_demo_data.sql .
EXPOSE 9092
ENTRYPOINT ["java", "-jar", "app.jar"]
