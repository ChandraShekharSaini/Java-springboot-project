## Optimizing image example ##
# Stage 1 — Build JAR
FROM maven:3.9.9-amazoncorretto-11 AS builder
WORKDIR /app
COPY . /app
RUN mvn clean package -Dspring.profiles.active=build -DskipTests

# Stage 2 — Run JAR
FROM amazoncorretto:11-alpine-jdk
WORKDIR /app

# Copy the built JAR from the builder stage
COPY --from=builder /app/target/*.jar app.jar

#Set default environment variables (can be overridden at runtime)
ENV SPRING_DATASOURCE_URL="jdbc:mysql://sopping-database.mysql.database.azure.com:3306/springboot?createDatabaseIfNotExist=true"
ENV SPRING_DATASOURCE_USERNAME="azureuser"
ENV SPRING_DATASOURCE_PASSWORD="Chandra890890"
ENV SPRING_JPA_HIBERNATE_DDL_AUTO="update"
ENV SERVER_PORT=8084

# Expose the port (optional)
EXPOSE 8084

# Start the application
CMD ["java", "-jar", "app.jar"]






