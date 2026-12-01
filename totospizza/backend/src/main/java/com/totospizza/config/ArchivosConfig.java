package com.totospizza.config;

import java.nio.file.Path;
import java.time.Clock;

import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.web.servlet.config.annotation.ResourceHandlerRegistry;
import org.springframework.web.servlet.config.annotation.WebMvcConfigurer;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

import com.totospizza.service.archivo.AlmacenImagenService;
import com.totospizza.service.impl.archivo.AlmacenImagenCloudinaryServiceImpl;
import com.totospizza.service.impl.archivo.AlmacenImagenServiceImpl;

/**
 * Elige dónde se guardan las imágenes subidas:
 * Cloudinary si existe {@code CLOUDINARY_URL}; si no, la carpeta local servida en {@code /uploads/**}.
 */
@Slf4j
@Configuration
@RequiredArgsConstructor
@EnableConfigurationProperties({ArchivosProperties.class, CloudinaryProperties.class})
public class ArchivosConfig implements WebMvcConfigurer {

    public static final String RUTA_PUBLICA = "/uploads/";

    private final ArchivosProperties propiedades;

    @Bean
    public AlmacenImagenService almacenImagenService(CloudinaryProperties cloudinary, Clock clock) {
        if (cloudinary.habilitado()) {
            log.info("Imágenes: Cloudinary (cuenta {})", cloudinary.credenciales().cloudName());
            return new AlmacenImagenCloudinaryServiceImpl(propiedades, cloudinary, clock);
        }
        log.info("Imágenes: carpeta local '{}' (define CLOUDINARY_URL para usar Cloudinary)", propiedades.directorio());
        return new AlmacenImagenServiceImpl(propiedades);
    }

    @Override
    public void addResourceHandlers(ResourceHandlerRegistry registry) {
        String carpeta = Path.of(propiedades.directorio()).toAbsolutePath().normalize().toUri().toString();
        registry.addResourceHandler(RUTA_PUBLICA + "**")
                .addResourceLocations(carpeta.endsWith("/") ? carpeta : carpeta + "/")
                .setCachePeriod(86_400);
    }
}
