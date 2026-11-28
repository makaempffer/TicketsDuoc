package com.duoc.orders.config;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnExpression;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.client.RestClient;
import software.amazon.awssdk.regions.Region;
import software.amazon.awssdk.services.sqs.SqsClient;

@Configuration
public class AppConfig {
    @Value("${users.service.url}")
    private String usersServiceUrl;

    @Value("${tickets.service.url}")
    private String ticketsServiceUrl;

    @Value("${aws.region:us-east-1}")
    private String awsRegion;

    @Bean
    public RestClient usersClient() {
        return RestClient.builder().baseUrl(usersServiceUrl).build();
    }

    @Bean
    public RestClient ticketsClient() {
        return RestClient.builder().baseUrl(ticketsServiceUrl).build();
    }

    @Bean(destroyMethod = "close")
    @ConditionalOnExpression("!'${sqs.queue.url:}'.isEmpty()")
    public SqsClient sqsClient() {
        return SqsClient.builder().region(Region.of(awsRegion)).build();
    }
}
