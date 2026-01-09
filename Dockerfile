# Stage 1: build with Maven + JDK8
FROM maven:3.6.3-jdk-8 AS build
WORKDIR /app
COPY pom.xml .
RUN mvn dependency:go-offline -B
COPY src ./src
RUN mvn clean package -DskipTests

# Stage 2: runtime - Tomcat 8.5 + JRE8
FROM tomcat:8.5-jre8
ENV CATALINA_HOME=/usr/local/tomcat
# remove default apps
RUN rm -rf $CATALINA_HOME/webapps/*
# copy WAR as root app
COPY --from=build /app/target/jsf-jpa-primefaces.war $CATALINA_HOME/webapps/ROOT.war
EXPOSE 8080
CMD ["catalina.sh", "run"]