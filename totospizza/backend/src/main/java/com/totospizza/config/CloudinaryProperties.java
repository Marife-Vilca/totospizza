package com.totospizza.config;

import java.net.URI;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;
import org.springframework.util.StringUtils;

/**
 * Cuenta de Cloudinary para las imágenes que sube el administrador.
 *
 * @param url     valor de {@code CLOUDINARY_URL} (panel de Cloudinary → API Keys):
 *                {@code cloudinary://<api_key>:<api_secret>@<cloud_name>}. Vacío = se usa el disco local.
 * @param carpeta carpeta raíz dentro de la cuenta
 */
@ConfigurationProperties(prefix = "app.cloudinary")
public record CloudinaryProperties(
        String url,
        @DefaultValue("totospizza") String carpeta
) {

    public boolean habilitado() {
        return StringUtils.hasText(url);
    }

    public Credenciales credenciales() {
        URI uri = URI.create(url.trim());
        String usuario = uri.getUserInfo();
        int separador = usuario == null ? -1 : usuario.indexOf(':');
        if (!"cloudinary".equals(uri.getScheme()) || separador < 1 || !StringUtils.hasText(uri.getHost())) {
            throw new IllegalStateException(
                    "CLOUDINARY_URL debe tener el formato cloudinary://<api_key>:<api_secret>@<cloud_name>");
        }
        return new Credenciales(uri.getHost(), usuario.substring(0, separador), usuario.substring(separador + 1));
    }

    public record Credenciales(String cloudName, String apiKey, String apiSecret) {

        @Override
        public String toString() {
            return "Credenciales[cloudName=" + cloudName + ", apiKey=" + apiKey + ", apiSecret=***]";
        }
    }
}
