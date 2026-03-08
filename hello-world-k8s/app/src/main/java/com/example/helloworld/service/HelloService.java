package com.example.helloworld.service;

import com.example.helloworld.dto.HelloResponse;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.time.LocalDateTime;

/**
 * HelloService - Business logic layer
 *
 * LESSON LEARNED - Spring Boot Environment Variable Binding:
 *
 * Spring Boot maps env vars using RELAXED BINDING rules:
 *   ENV VAR NAME          →  @Value property
 *   APP_NAME              →  ${app.name}
 *   APP_VERSION           →  ${app.version}
 *   POD_NAME              →  ${pod.name}
 *   KUBERNETES_NAMESPACE  →  ${kubernetes.namespace}
 *
 * So in your deployment YAML:
 *   - name: APP_NAME
 *     value: "hello-world"
 * maps to:
 *   @Value("${app.name:hello-world}")
 *
 * WRONG approach (what caused bugs in our project):
 *   @Value("${spring.redis.host:redis}")   ← default 'redis' is Docker Compose hostname!
 *   Must use K8s DNS: redis.infra.svc.cluster.local
 *
 * CORRECT approach:
 *   Pass correct K8s DNS via env vars in deployment.yaml
 *   and use matching @Value annotations.
 */
@Slf4j
@Service
public class HelloService {

    // LESSON LEARNED: Always provide K8s-aware defaults
    // Default values should be K8s DNS names, not Docker Compose hostnames!
    @Value("${app.name:hello-world}")
    private String appName;

    @Value("${app.version:1.0.0}")
    private String appVersion;

    @Value("${app.environment:local}")
    private String environment;

    // LESSON LEARNED: Inject pod name and namespace via Downward API
    // This is extremely useful for debugging which pod is serving traffic
    @Value("${pod.name:unknown}")
    private String podName;

    @Value("${pod.namespace:unknown}")
    private String namespace;

    public HelloResponse getHello() {
        log.info("Building hello response for pod: {}", podName);
        return HelloResponse.builder()
                .message("Hello, World!")
                .appName(appName)
                .version(appVersion)
                .environment(environment)
                .podName(podName)
                .namespace(namespace)
                .timestamp(LocalDateTime.now())
                .build();
    }

    public HelloResponse getHelloByName(String name) {
        log.info("Building personalized hello for: {}", name);
        return HelloResponse.builder()
                .message("Hello, " + name + "!")
                .appName(appName)
                .version(appVersion)
                .environment(environment)
                .podName(podName)
                .namespace(namespace)
                .timestamp(LocalDateTime.now())
                .build();
    }

    public HelloResponse getInfo() {
        log.info("Building info response");
        return HelloResponse.builder()
                .message("App is running!")
                .appName(appName)
                .version(appVersion)
                .environment(environment)
                .podName(podName)
                .namespace(namespace)
                .timestamp(LocalDateTime.now())
                .build();
    }
}
