package group2d.promo_graud.shared.config;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.web.client.RestClient;

@Configuration
public class RestClientConfig {

    @Bean
    public RestClient.Builder restClientBuilder() {
        SimpleClientHttpRequestFactory factory = new SimpleClientHttpRequestFactory();

        factory.setConnectTimeout(3000);
        factory.setReadTimeout(5000);

        return RestClient.builder().requestFactory(factory);
    }

    @Bean
    public RestClient webhookRestClient(RestClient.Builder restClientBuilder) {

        return restClientBuilder.clone().defaultHeader("Content-Type", "application/json").build();
    }
}
