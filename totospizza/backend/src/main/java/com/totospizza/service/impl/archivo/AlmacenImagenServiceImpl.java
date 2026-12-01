package com.totospizza.service.impl.archivo;

import java.io.IOException;
import java.io.InputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.StandardCopyOption;
import java.util.UUID;

import org.springframework.web.multipart.MultipartFile;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;

import com.totospizza.config.ArchivosConfig;
import com.totospizza.config.ArchivosProperties;
import com.totospizza.exception.ReglaNegocioException;
import com.totospizza.model.enums.CarpetaImagen;
import com.totospizza.service.archivo.AlmacenImagenService;

/**
 * Guarda la imagen en una carpeta local con un nombre aleatorio (no se puede pisar otro archivo).
 * Solo para desarrollo: en la nube el disco se borra en cada reinicio; ahí se usa Cloudinary.
 * El bean se crea en {@link ArchivosConfig}.
 */
@Slf4j
@RequiredArgsConstructor
public class AlmacenImagenServiceImpl implements AlmacenImagenService {

    private final ArchivosProperties propiedades;

    @Override
    public String guardar(MultipartFile archivo, CarpetaImagen carpeta) {
        String extension = ValidadorImagen.validar(archivo, propiedades.tamanoMaximoImagen());
        Path destinoCarpeta = Path.of(propiedades.directorio(), carpeta.ruta()).toAbsolutePath().normalize();
        String nombre = UUID.randomUUID() + "." + extension;
        Path destino = destinoCarpeta.resolve(nombre).normalize();
        try (InputStream contenido = archivo.getInputStream()) {
            Files.createDirectories(destinoCarpeta);
            Files.copy(contenido, destino, StandardCopyOption.REPLACE_EXISTING);
        } catch (IOException e) {
            log.error("No se pudo guardar la imagen en {}", destino, e);
            throw new ReglaNegocioException("IMAGEN_NO_GUARDADA", "No pudimos guardar la imagen. Inténtalo de nuevo");
        }
        return ArchivosConfig.RUTA_PUBLICA + carpeta.ruta() + "/" + nombre;
    }
}
