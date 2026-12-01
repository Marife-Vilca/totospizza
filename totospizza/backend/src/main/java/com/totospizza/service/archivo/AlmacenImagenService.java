package com.totospizza.service.archivo;

import org.springframework.web.multipart.MultipartFile;

import com.totospizza.model.enums.CarpetaImagen;

/**
 * Guarda las imágenes que sube el administrador.
 * Hay dos implementaciones: disco local (desarrollo) y Cloudinary (nube).
 */
public interface AlmacenImagenService {

    /**
     * Valida y guarda la imagen.
     *
     * @return URL absoluta ({@code https://res.cloudinary.com/...}) o ruta local
     *         ({@code /uploads/productos/3f2a….webp}) que el controlador completa con el host
     */
    String guardar(MultipartFile archivo, CarpetaImagen carpeta);
}
