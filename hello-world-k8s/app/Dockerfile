# =============================================================================
# Dockerfile - Hello World Spring Boot
# =============================================================================
#
# LESSON LEARNED - Multi-stage build:
# Use multi-stage build to keep final image small.
# Build stage compiles, runtime stage only has JRE not full JDK.
#
# LESSON LEARNED - Always use specific versions:
# Don't use 'latest' tag for base images in production!
# =============================================================================

# Stage 1: Build
FROM maven:3.9.6-eclipse-temurin-17 AS builder
WORKDIR /app
COPY pom.xml .
# Download dependencies first (cached layer - speeds up rebuilds)
RUN mvn dependency:go-offline -B
COPY src ./src
RUN mvn clean package -DskipTests

# Stage 2: Runtime
# LESSON LEARNED: Use JRE not JDK for runtime - smaller image!
FROM eclipse-temurin:17-jre-alpine
WORKDIR /app

# Add non-root user for security best practices
RUN addgroup -S appgroup && adduser -S appuser -G appgroup
USER appuser

COPY --from=builder /app/target/*.jar app.jar

# LESSON LEARNED: Always document exposed ports
EXPOSE 8080

# LESSON LEARNED: Use exec form for proper signal handling
# This ensures graceful shutdown works correctly in K8s
ENTRYPOINT ["java", "-jar", "app.jar"]
