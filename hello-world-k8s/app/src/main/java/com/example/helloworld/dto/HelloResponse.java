package com.example.helloworld.dto;

import lombok.Builder;
import lombok.Data;
import java.time.LocalDateTime;

/**
 * HelloResponse DTO
 *
 * LESSON LEARNED:
 * Always use proper POJOs/DTOs with Jackson annotations
 * instead of raw Maps (LinkedHashMap etc.).
 *
 * Raw Maps cause:
 * "No converter for [class java.util.LinkedHashMap]"
 * errors when serializing responses.
 *
 * Always use @Data + @Builder from Lombok for clean DTOs.
 */
@Data
@Builder
public class HelloResponse {
    private String message;
    private String appName;
    private String version;
    private String environment;
    private String podName;
    private String namespace;
    private LocalDateTime timestamp;
}
