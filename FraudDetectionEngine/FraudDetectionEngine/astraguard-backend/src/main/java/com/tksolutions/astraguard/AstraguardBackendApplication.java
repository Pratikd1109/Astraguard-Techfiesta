package com.tksolutions.astraguard;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.kafka.annotation.EnableKafka;

@EnableKafka
@SpringBootApplication
public class AstraguardBackendApplication {

	public static void main(String[] args) {
		SpringApplication.run(AstraguardBackendApplication.class, args);
	}
}
