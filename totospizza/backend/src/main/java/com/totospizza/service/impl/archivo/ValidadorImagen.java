package com.totospizza.service.impl.archivo;

import java.io.IOException;
import java.io.InputStream;
import java.util.Arrays;

import org.springframework.util.unit.DataSize;
import org.springframework.web.multipart.MultipartFile;

import com.totospizza.exception.ReglaNegocioException;

/**
 * Reglas comunes a cualquier almacén de imágenes: obligatoria, tamaño máximo y formato.
 * El tipo se comprueba por los primeros bytes del archivo (no por su nombre),
 * así nadie puede subir un ejecutable renombrado.
 */
final class ValidadorImagen {

    private ValidadorImagen() {
    }

    /**
     * @return extensión real del archivo: {@code jpg}, {@code png} o {@code webp}
     */
    static String validar(MultipartFile archivo, DataSize tamanoMaximo) {
        if (archivo == null || archivo.isEmpty()) {
            throw new ReglaNegocioException("IMAGEN_REQUERIDA", "Elige una imagen para subir");
        }
        if (archivo.getSize() > tamanoMaximo.toBytes()) {
            throw new ReglaNegocioException("IMAGEN_MUY_GRANDE",
                    "La imagen pesa más de " + tamanoMaximo.toMegabytes() + " MB");
        }
        return extension(archivo);
    }

    private static String extension(MultipartFile archivo) {
        byte[] cabecera = new byte[12];
        try (InputStream contenido = archivo.getInputStream()) {
            int leidos = contenido.readNBytes(cabecera, 0, cabecera.length);
            cabecera = Arrays.copyOf(cabecera, leidos);
        } catch (IOException e) {
            throw new ReglaNegocioException("IMAGEN_INVALIDA", "No pudimos leer la imagen");
        }
        if (empiezaCon(cabecera, 0xFF, 0xD8, 0xFF)) {
            return "jpg";
        }
        if (empiezaCon(cabecera, 0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A)) {
            return "png";
        }
        if (cabecera.length >= 12 && empiezaCon(cabecera, 'R', 'I', 'F', 'F')
                && cabecera[8] == 'W' && cabecera[9] == 'E' && cabecera[10] == 'B' && cabecera[11] == 'P') {
            return "webp";
        }
        throw new ReglaNegocioException("IMAGEN_INVALIDA", "Solo se aceptan imágenes JPG, PNG o WebP");
    }

    private static boolean empiezaCon(byte[] datos, int... firma) {
        if (datos.length < firma.length) {
            return false;
        }
        for (int i = 0; i < firma.length; i++) {
            if ((datos[i] & 0xFF) != firma[i]) {
                return false;
            }
        }
        return true;
    }
}
