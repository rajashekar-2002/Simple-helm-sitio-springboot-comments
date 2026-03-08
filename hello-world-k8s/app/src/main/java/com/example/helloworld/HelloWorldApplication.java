package com.example.helloworld;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

/**
 * Hello World Spring Boot Application
 *
 * Production-grade demo incorporating all K8s deployment lessons learned.
 *
 * @EnableScheduling - Required for health scheduler to push periodic updates
 */
@SpringBootApplication
@EnableScheduling
public class HelloWorldApplication {
    public static void main(String[] args) {
        SpringApplication.run(HelloWorldApplication.class, args);
    }
}
