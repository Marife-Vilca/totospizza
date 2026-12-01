package com.totospizza.service.impl.archivo;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Clock;
import java.util.HexFormat;
import java.util.Map;
import java.util.UUID;

import org.springframework.core.ParameterizedTypeReference;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.http.MediaType;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;
import org.springframework.web.multipart.MultipartFile;

import lombok.extern.slf4j.Slf4j;

import com.totospizza.config.ArchivosProperties;
import com.totospizza.config.CloudinaryProperties;
import com.totospizza.exception.ReglaNegocioException;
import com.totospizza.model.enums.CarpetaImagen;
import com.totospizza.service.archivo.AlmacenImagenService;

/**
 * Sube la imagen a Cloudinary con una subida firmada (API REST, sin SDK).
 * Devuelve la URL https con {@code f_auto,q_auto}: Cloudinary entrega WebP/AVIF comprimido según el navegador.
 * El bean se crea en {@link com.totospizza.config.ArchivosConfig} cuando existe {@code CLOUDINARY_URL}.
 */
@Slf4j
public class AlmacenImagenCloudinaryServiceImpl implements AlmacenImagenService {

    private static final String API = "https://api.cloudinary.com/v1_1/";
    private static final String OPTIMIZACION = "/upload/f_auto,q_auto/";

    private final ArchivosProperties archivos;
    private final CloudinaryProperties.Credenciales credenciales;
    private final String carpetaRaiz;
    private final Clock clock;
    private final RestClient restClient;

    public AlmacenImagenCloudinaryServiceImpl(ArchivosProperties archivos, CloudinaryProperties cloudinary, Clock clock) {
        this.archivos = archivos;
        this.credenciales = cloudinary.credenciales();
        this.carpetaRaiz = cloudinary.carpeta();
        this.clock = clock;
        this.restClient = RestClient.create();
    }

    @Override
    public String guardar(MultipartFile archivo, CarpetaImagen carpeta) {
        ValidadorImagen.validar(archivo, archivos.tamanoMaximoImagen());

        String folder = carpetaRaiz + "/" + carpeta.ruta();
        String publicId = UUID.randomUUID().toString();
        String timestamp = String.valueOf(clock.instant().getEpochSecond());
        // Cloudinary firma los parámetros en orden alfabético: folder, public_id, timestamp.
        String firma = sha1("folder=" + folder + "&public_id=" + publicId + "&timestamp=" + timestamp
                + credenciales.apiSecret());

        MultiValueMap<String, Object> formulario = new LinkedMultiValueMap<>();
        formulario.add("file", recurso(archivo));
        formulario.add("api_key", credenciales.apiKey());
        formulario.add("timestamp", timestamp);
        formulario.add("folder", folder);
        formulario.add("public_id", publicId);
        formulario.add("signature", firma);

        try {
            Map<String, Object> respuesta = restClient.post()
                    .uri(API + credenciales.cloudName() + "/image/upload")
                    .contentType(MediaType.MULTIPART_FORM_DATA)
                    .body(formulario)
                    .retrieve()
                    .body(new ParameterizedTypeReference<Map<String, Object>>() { });
            Object url = respuesta == null ? null : respuesta.get("secure_url");
            if (url == null) {
                throw new RestClientException("Cloudinary no devolvió secure_url");
            }
            return url.toString().replace("/upload/", OPTIMIZACION);
        } catch (RestClientException e) {
            log.error("No se pudo subir la imagen a Cloudinary (carpeta {})", folder, e);
            throw new ReglaNegocioException("IMAGEN_NO_GUARDADA", "No pudimos guardar la imagen. Inténtalo de nuevo");
        }
    }

    private static ByteArrayResource recurso(MultipartFile archivo) {
        try {
            String nombre = archivo.getOriginalFilename() == null ? "imagen" : archivo.getOriginalFilename();
            return new ByteArrayResource(archivo.getBytes()) {
                @Override
                public String getFilename() {
                    return nombre;
                }
            };
        } catch (IOException e) {
            throw new ReglaNegocioException("IMAGEN_INVALIDA", "No pudimos leer la imagen");
        }
    }

    private static String sha1(String texto) {
        try {
            byte[] hash = MessageDigest.getInstance("SHA-1").digest(texto.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(hash);
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException("SHA-1 no disponible", e);
        }
    }
}
