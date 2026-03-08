package com.example.helloworld.controller;

import com.example.helloworld.dto.HelloResponse;
import com.example.helloworld.service.HelloService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

/**
 * HelloController - Main REST controller
 *
 * LESSON LEARNED:
 * Keep controllers thin - delegate logic to services.
 * This makes testing and debugging easier.
 */
@Slf4j
@RestController
@RequestMapping("/api")
@RequiredArgsConstructor
public class HelloController {

    private final HelloService helloService;

    /**
     * GET /api/hello
     * Returns a hello world message with environment info
     */
    @GetMapping("/hello")
    public ResponseEntity<HelloResponse> hello() {
        log.info("Received GET /api/hello request");
        return ResponseEntity.ok(helloService.getHello());
    }

    /**
     * GET /api/hello/{name}
     * Returns a personalized hello message
     */
    @GetMapping("/hello/{name}")
    public ResponseEntity<HelloResponse> helloName(@PathVariable String name) {
        log.info("Received GET /api/hello/{} request", name);
        return ResponseEntity.ok(helloService.getHelloByName(name));
    }

    /**
     * GET /api/info
     * Returns app info - useful for debugging which pod/version is serving
     *
     * LESSON LEARNED:
     * Always expose an info endpoint so you can verify
     * which pod is serving traffic during K8s debugging.
     */
    @GetMapping("/info")
    public ResponseEntity<HelloResponse> info() {
        log.info("Received GET /api/info request");
        return ResponseEntity.ok(helloService.getInfo());
    }
}
